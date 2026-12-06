#include "config.h"
#include "encoder_ctrl.h"
#include "ssr_ctrl.h"

Encoder enc1(ENC1_CLK_PIN, ENC1_DT_PIN, ENC1_SW_PIN);
Encoder enc2(ENC2_CLK_PIN, ENC2_DT_PIN, ENC2_SW_PIN);

// Full-step quadrature state machine (Ben Buxton's rotary decoder). A step is
// emitted only after a complete valid sequence returning to the detent
// position (both pins high); any invalid sequence (contact chatter) resets to
// idle instead of leaving a partial count behind.
#define R_START     0x0
#define R_CW_FINAL  0x1
#define R_CW_BEGIN  0x2
#define R_CW_NEXT   0x3
#define R_CCW_BEGIN 0x4
#define R_CCW_FINAL 0x5
#define R_CCW_NEXT  0x6
#define DIR_CW      0x10
#define DIR_CCW     0x20

// Input index = (CLK << 1) | DT. CW (clockwise) emits +1.
static const uint8_t kTable[7][4] = {
    /* R_START     */ {R_START,    R_CW_BEGIN,  R_CCW_BEGIN, R_START},
    /* R_CW_FINAL  */ {R_CW_NEXT,  R_START,     R_CW_FINAL,  R_START | DIR_CW},
    /* R_CW_BEGIN  */ {R_CW_NEXT,  R_CW_BEGIN,  R_START,     R_START},
    /* R_CW_NEXT   */ {R_CW_NEXT,  R_CW_BEGIN,  R_CW_FINAL,  R_START},
    /* R_CCW_BEGIN */ {R_CCW_NEXT, R_START,     R_CCW_BEGIN, R_START},
    /* R_CCW_FINAL */ {R_CCW_NEXT, R_CCW_FINAL, R_START,     R_START | DIR_CCW},
    /* R_CCW_NEXT  */ {R_CCW_NEXT, R_CCW_FINAL, R_CCW_BEGIN, R_START},
};

void Encoder::begin() {
    pinMode(_clk, INPUT_PULLUP);
    pinMode(_dt,  INPUT_PULLUP);
    pinMode(_sw,  INPUT_PULLUP);
    _cand = _pinStable = (digitalRead(_clk) << 1) | digitalRead(_dt);
    _candCount = 0;
    _state = R_START;
}

// Runs in the timer ISR at ENC_SAMPLE_HZ.
void Encoder::sample() {
    uint8_t in = (digitalRead(_clk) << 1) | digitalRead(_dt);
    if (in != _cand) {
        _cand = in;
        _candCount = 0;
        return;
    }
    if (_candCount < ENC_DEBOUNCE_SAMPLES) _candCount++;
    if (_candCount < ENC_DEBOUNCE_SAMPLES || _cand == _pinStable) return;

    _pinStable = _cand;
    _state = kTable[_state & 0x0f][_pinStable];
    if      (_state & DIR_CW)  _steps++;
    else if (_state & DIR_CCW) _steps--;
}

int Encoder::takeDelta() {
    noInterrupts();
    int d = _steps;
    _steps = 0;
    interrupts();
    return d;
}

void Encoder::update() {
    bool reading = (digitalRead(_sw) == LOW);   // pressed = LOW
    uint32_t now = millis();
    if (reading != _lastReading) {
        _lastReading = reading;
        _lastChange  = now;
    }
    if (now - _lastChange >= BUTTON_DEBOUNCE_MS && reading != _stable) {
        _stable = reading;
        if (_stable) _pressed = true;
    }
}

bool Encoder::takePress() {
    bool p = _pressed;
    _pressed = false;
    return p;
}

// TC3 as a 16-bit match-frequency timer: 48 MHz / 64 / ENC_SAMPLE_HZ.
static void sampleTimerBegin() {
    GCLK->CLKCTRL.reg = GCLK_CLKCTRL_CLKEN | GCLK_CLKCTRL_GEN_GCLK0 | GCLK_CLKCTRL_ID_TCC2_TC3;
    while (GCLK->STATUS.bit.SYNCBUSY);

    TC3->COUNT16.CTRLA.reg = TC_CTRLA_SWRST;
    while (TC3->COUNT16.STATUS.bit.SYNCBUSY);
    while (TC3->COUNT16.CTRLA.bit.SWRST);

    TC3->COUNT16.CTRLA.reg = TC_CTRLA_MODE_COUNT16 | TC_CTRLA_WAVEGEN_MFRQ |
                             TC_CTRLA_PRESCALER_DIV64;
    TC3->COUNT16.CC[0].reg = (F_CPU / 64 / ENC_SAMPLE_HZ) - 1;
    while (TC3->COUNT16.STATUS.bit.SYNCBUSY);

    TC3->COUNT16.INTENSET.reg = TC_INTENSET_MC0;
    NVIC_EnableIRQ(TC3_IRQn);

    TC3->COUNT16.CTRLA.bit.ENABLE = 1;
    while (TC3->COUNT16.STATUS.bit.SYNCBUSY);
}

extern "C" void TC3_Handler() {
    if (TC3->COUNT16.INTFLAG.bit.MC0) {
        TC3->COUNT16.INTFLAG.reg = TC_INTFLAG_MC0;   // clear
        enc1.sample();
        enc2.sample();
    }
}

void encodersBegin() {
    enc1.begin();
    enc2.begin();
    sampleTimerBegin();
}

void encodersUpdate() {
    enc1.update();
    enc2.update();

    // Encoder 1: duty cycle
    int d = enc1.takeDelta();
    if (d != 0) {
        int duty = constrain(ssr1.getDutyCycle() + d * DUTY_STEP, 0, 100);
        if (duty != ssr1.getDutyCycle()) ssr1.setParams(duty, ssr1.getDuration());   // skip no-op clicks at the limits
    }

    // Encoder 2: duration
    d = enc2.takeDelta();
    if (d != 0) {
        int t = (int)(ssr1.getDuration() * 10.0f + 0.5f);   // tenths of a second
        for (; d > 0; d--) t += (t < 10) ? DURATION_FINE_TENTHS : (t < 100) ? DURATION_MID_TENTHS : DURATION_COARSE_TENTHS;
        for (; d < 0; d++) t -= (t > 100) ? DURATION_COARSE_TENTHS : (t > 10) ? DURATION_MID_TENTHS : DURATION_FINE_TENTHS;
        if (t < DURATION_MIN_TENTHS) t = DURATION_MIN_TENTHS;
        float dur = t / 10.0f;
        if (dur != ssr1.getDuration()) ssr1.setParams(ssr1.getDutyCycle(), dur);
    }

    // Button 1: PWM/ALWAYS_ON -> DISABLED, DISABLED -> PWM
    if (enc1.takePress()) {
        if (ssr1.getState() == SsrState::DISABLED) ssr1.enable();
        else                                       ssr1.disable();
    }

    // Button 2: PWM/DISABLED -> ALWAYS_ON, ALWAYS_ON -> PWM
    if (enc2.takePress()) {
        if (ssr1.getState() == SsrState::ALWAYS_ON) ssr1.enable();
        else                                        ssr1.setOn();
    }
}
