#pragma once
#include <Arduino.h>

enum class SsrState { PWM, DISABLED, ALWAYS_ON };

// Slow software PWM for a solid state relay on one output pin.
class SsrController {
public:
    explicit SsrController(uint8_t pin) : _pin(pin) {}

    void begin(int duty_cycle, float duration_s);
    void setParams(int duty_cycle, float duration_s);
    void update();
    void enable();    // -> PWM, fresh cycle starting off
    void disable();   // output held off
    void setOn();     // output held on

    SsrState getState() const { return _state; }

    bool  isOn()         const { return _on; }
    int   getDutyCycle() const { return _duty_cycle; }
    float getDuration()  const { return _duration_ms / 1000.0f; }

private:
    uint8_t  _pin;
    int      _duty_cycle  = 0;
    uint32_t _duration_ms = 0;
    uint32_t _on_ms       = 0;
    uint32_t _cycle_start = 0;
    bool     _on          = false;
    SsrState _state       = SsrState::PWM;

    void setOutput(bool on);
};

extern SsrController ssr1;
