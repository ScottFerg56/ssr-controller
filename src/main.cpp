#include <Arduino.h>
#include "config.h"
#include <Wire.h>
#include "ssr_ctrl.h"
#include "display_ctrl.h"
#include "encoder_ctrl.h"

static bool displayOk = false;

static void i2cScan() {
    Serial.print("I2C devices:");
    for (uint8_t a = 1; a < 127; a++) {
        Wire.beginTransmission(a);
        if (Wire.endTransmission() == 0) { Serial.print(" 0x"); Serial.print(a, HEX); }
    }
    Serial.println();
}

void setup() {
    Serial.begin(115200);
    delay(500);   // don't wait on USB serial; board must run standalone

    // SSR2 is wired but unused for now: hold it off.
    pinMode(SSR2_PIN, OUTPUT);
    digitalWrite(SSR2_PIN, LOW);

    Wire.begin();
    Wire.setClock(400000);   // faster OLED refresh
    i2cScan();
    encodersBegin();
    displayOk = displayBegin();
    Serial.println(displayOk ? "Display OK" : "Display NOT found");

    ssr1.begin(DEFAULT_DUTY_CYCLE, DEFAULT_DURATION);
    Serial.print("SSR1 PWM: duty ");
    Serial.print(ssr1.getDutyCycle());
    Serial.print("%, cycle ");
    Serial.print(ssr1.getDuration());
    Serial.println("s");
}

void loop() {
    ssr1.update();
    if (displayOk) displayUpdate();

    encodersUpdate();
}
