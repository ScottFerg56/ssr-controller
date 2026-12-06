#include "ssr_ctrl.h"
#include "config.h"

SsrController ssr1(SSR1_PIN);

void SsrController::setOutput(bool on) {
    if (on == _on) return;
    _on = on;
    digitalWrite(_pin, _on ? HIGH : LOW);
    Serial.println(_on ? "SSR1 ON" : "SSR1 OFF");
}

void SsrController::begin(int duty_cycle, float duration_s) {
    pinMode(_pin, OUTPUT);
    digitalWrite(_pin, LOW);
    _on    = false;
    _state = SsrState::PWM;
    setParams(duty_cycle, duration_s);
}

// Applies immediately: output goes off and a fresh cycle starts in its off phase.
void SsrController::setParams(int duty_cycle, float duration_s) {
    _duty_cycle  = constrain(duty_cycle, 0, 100);
    _duration_ms = (uint32_t)(duration_s * 1000.0f);
    _on_ms       = (uint32_t)((uint64_t)_duration_ms * _duty_cycle / 100);
    _cycle_start = millis();
    if (_state == SsrState::PWM) setOutput(false);
    Serial.print("SSR1 params: duty ");
    Serial.print(_duty_cycle);
    Serial.print("%, cycle ");
    Serial.print(_duration_ms / 1000);
    Serial.print('.');
    Serial.print((_duration_ms % 1000) / 100);
    Serial.println("s");
}

void SsrController::enable() {
    _state       = SsrState::PWM;
    _cycle_start = millis();
    setOutput(false);
}

void SsrController::disable() {
    _state = SsrState::DISABLED;
    setOutput(false);
}

void SsrController::setOn() {
    _state = SsrState::ALWAYS_ON;
    setOutput(true);
}

// Each cycle is OFF for (duration - on_time), then ON for on_time.
void SsrController::update() {
    if (_state != SsrState::PWM) return;

    uint32_t elapsed = millis() - _cycle_start;
    if (elapsed >= _duration_ms) {
        _cycle_start = millis();
        elapsed = 0;
    }
    setOutput(elapsed >= (_duration_ms - _on_ms));
}
