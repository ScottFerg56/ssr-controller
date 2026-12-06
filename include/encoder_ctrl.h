#pragma once
#include <Arduino.h>

// KY-040 quadrature encoder. CLK/DT are sampled by a hardware timer (ENC_SAMPLE_HZ)
// (TC3) and debounced: a new pin state is accepted only after it has been
// stable for ENC_DEBOUNCE_SAMPLES samples. Accepted states drive a full-step
// quadrature state machine. This is immune to contact chatter and to the main
// loop being blocked (e.g. while sending a frame to the OLED).
// The switch is polled and debounced in update().
class Encoder {
public:
    Encoder(uint8_t clk, uint8_t dt, uint8_t sw) : _clk(clk), _dt(dt), _sw(sw) {}

    void begin();
    void sample();                 // called from the timer ISR

    void update();                 // poll + debounce the button
    int  takeDelta();              // detents turned since last call (+ / -)
    bool takePress();              // true once per button press

private:
    uint8_t _clk, _dt, _sw;
    volatile uint8_t _state = 0;   // decoder state
    volatile int     _steps = 0;

    uint8_t _cand      = 3;        // candidate pin state (CLK<<1 | DT)
    uint8_t _candCount = 0;
    uint8_t _pinStable = 3;        // debounced pin state

    bool     _lastReading = false;
    bool     _stable      = false;
    bool     _pressed     = false;
    uint32_t _lastChange  = 0;
};

extern Encoder enc1;   // duty
extern Encoder enc2;   // duration

void encodersBegin();
void encodersUpdate();
