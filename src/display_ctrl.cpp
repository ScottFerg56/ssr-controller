#include <Wire.h>
#include <Adafruit_SSD1306.h>
#include "config.h"
#include "display_ctrl.h"
#include "ssr_ctrl.h"

#define SCREEN_WIDTH  128
#define SCREEN_HEIGHT  64
#define OLED_RESET     -1

// Yellow zone: rows 0-15 (state bar). Blue zone: rows 16-63 (values).
#define BAR_X   2
#define BAR_Y   2
#define BAR_W   (SCREEN_WIDTH - 4)
#define BAR_H   (16 - 4)

static Adafruit_SSD1306 display(SCREEN_WIDTH, SCREEN_HEIGHT, &Wire, OLED_RESET);

static bool  lastOn       = false;
static int   lastDuty     = -1;
static float lastDuration = -1.0f;
static SsrState lastState = SsrState::PWM;
static bool  first        = true;

bool displayBegin() {
    if (!display.begin(SSD1306_SWITCHCAPVCC, OLED_ADDR)) return false;
    display.clearDisplay();
    display.display();
    return true;
}

static void drawBar(bool on) {
    display.fillRect(BAR_X, BAR_Y, BAR_W, BAR_H, BLACK);
    if (on) display.fillRect(BAR_X, BAR_Y, BAR_W, BAR_H, WHITE);
    else    display.drawRect(BAR_X, BAR_Y, BAR_W, BAR_H, WHITE);
}

static void drawParams(int duty, float duration, SsrState state) {
    display.fillRect(0, 16, SCREEN_WIDTH, SCREEN_HEIGHT - 16, BLACK);
    display.setTextColor(WHITE);
    display.setTextSize(2);

    if (state == SsrState::DISABLED) {
        display.setCursor(22, 28);
        display.print("DISABLED");
        return;
    }
    if (state == SsrState::ALWAYS_ON) {
        display.setCursor(16, 28);
        display.print("ALWAYS ON");
        return;
    }

    char buf[16];
    int16_t x, y;
    uint16_t w, h;

    snprintf(buf, sizeof(buf), "%d%%", duty);
    display.getTextBounds(buf, 0, 0, &x, &y, &w, &h);
    display.setCursor((64 - w) / 2, 32);
    display.print(buf);

    // newlib-nano on SAMD has no float printf support: format tenths as integers.
    int tenths = (int)(duration * 10.0f + 0.5f);
    snprintf(buf, sizeof(buf), "%d.%d", tenths / 10, tenths % 10);
    display.getTextBounds(buf, 0, 0, &x, &y, &w, &h);
    display.setCursor(64 + (64 - w) / 2, 32);
    display.print(buf);
}

void displayUpdate() {
    SsrState state = ssr1.getState();
    bool  on    = ssr1.isOn();
    int   duty  = ssr1.getDutyCycle();
    float dur   = ssr1.getDuration();

    bool barChanged    = first || on != lastOn;
    bool paramsChanged = first || state != lastState || duty != lastDuty || dur != lastDuration;
    if (!barChanged && !paramsChanged) return;
    first = false;

    if (barChanged)    { drawBar(on);          lastOn = on; }
    if (paramsChanged) { drawParams(duty, dur, state); lastState = state; lastDuty = duty; lastDuration = dur; }
    display.display();
}
