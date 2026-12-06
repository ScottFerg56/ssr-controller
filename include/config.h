#pragma once

// --- Hardware ---
#define SSR1_PIN A3   // -> LAA110 #1 pin 1 (LED anode); pin 2 -> GND via 1K
#define SSR2_PIN A1   // -> LAA110 #2 pin 3 (LED anode); pin 4 -> GND (unused for now)

// --- SSR soft-PWM defaults ---
#define DEFAULT_DUTY_CYCLE  85    // percent (0-100)
#define DEFAULT_DURATION    8.0f  // seconds (full ON+OFF cycle)

// --- Display (SSD1306 128x64 two-tone, I2C on the Feather's SDA/SCL pads) ---
#define OLED_ADDR  0x3C

// --- KY-040 rotary encoders (module pull-ups tied to + : power from 3V, never 5V) ---
#define ENC1_CLK_PIN  5    // duty
#define ENC1_DT_PIN   6
#define ENC1_SW_PIN   10
#define ENC2_CLK_PIN  11   // duration
#define ENC2_DT_PIN   12
#define ENC2_SW_PIN   A2
#define BUTTON_DEBOUNCE_MS 25

// --- Control steps (same as relay-controller) ---
#define DUTY_STEP      5      // % per detent
#define DURATION_STEP  0.5f   // seconds per detent
#define DURATION_MIN   1.0f   // seconds
#define ENC_SAMPLE_HZ        4000  // timer sampling rate for CLK/DT
#define ENC_DEBOUNCE_SAMPLES 2     // a pin state must be stable this many samples (0.5 ms)
