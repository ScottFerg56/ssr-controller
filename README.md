# SSR Controller

A soft-PWM controller for a solid-state relay, built on the **Adafruit Feather M0** with two rotary encoders and an OLED display. A sibling of [relay-controller](https://github.com/ScottFerg56/relay-controller), using an optocoupler SSR (LAA110) instead of a mechanical relay, so the cycle can be much faster.

## Features

- **Soft PWM output** — configurable duty cycle (0–100%) and cycle duration (0.1 s and up)
- **Three output states** — PWM, always ON, and disabled
- **Rotary encoders** — two KY-040 encoders, one for duty cycle and one for duration
- **OLED display** — 128×64 two-tone display showing the output state and parameters
- **3D-printed case** — parametric OpenSCAD design in [`case/`](case)

---

## Hardware

| Component | Details |
|---|---|
| Microcontroller | Adafruit Feather M0 WiFi (ATSAMD21; WiFi unused) on a Feather Proto board |
| SSR 1 | LAA110 on the Proto board, LED anode driven from `A3` (pin 2 to GND via 1 kΩ) |
| SSR 2 | Second LAA110 channel on `A1`, wired but unused (held off) |
| Duty encoder | KY-040 on `5` (CLK), `6` (DT), `10` (SW) |
| Duration encoder | KY-040 on `11` (CLK), `12` (DT), `A2` (SW) |
| Display | SSD1306 128×64 OLED (two-tone: yellow top strip, blue main area), I2C address `0x3C` |

Power the KY-040 modules from **3V, never 5V**. Their pull-ups are tied to `+`, so 5 V would overdrive the Feather's inputs.

The OLED connects to the Feather's SDA/SCL pads.

---

## Controls

### Duty Encoder (left)
| Action | Effect |
|---|---|
| Rotate CW / CCW | Duty cycle ±5% per detent |
| Press | Toggle between PWM/ON and **Disabled** |

### Duration Encoder (right)
| Action | Effect |
|---|---|
| Rotate CW / CCW | Cycle duration: ±0.1 s per detent below 1 s, ±0.5 s from 1 to 10 s, ±1 s above 10 s (minimum 0.1 s) |
| Press | Toggle between **PWM** and **Always ON** |

### Output States

| State | Description | Display |
|---|---|---|
| **PWM** | SSR switches on/off per duty cycle and duration | Duty % and duration, with a bar that is solid in the ON phase and an outline in the OFF phase |
| **Always ON** | SSR held on, parameters preserved | `ALWAYS ON` |
| **Disabled** | SSR held off, parameters preserved | `DISABLED` |

---

## Configuration

All tunable constants live in `include/config.h`: pins, default duty and duration, step sizes, the encoder sampling rate and the debounce times.

The KY-040 encoders are read by a timer-based sampler with debouncing, not by pin interrupts, because the modules bounce badly.

---

## Building

Requires [PlatformIO](https://platformio.org/). With the project open:

```
pio run
```

To build and flash:

```
pio run --target upload
```

---

## Case

[`case/case.scad`](case/case.scad) is a parametric [OpenSCAD](https://openscad.org/) model of the enclosure. It is a 69 × 38 × 44 mm shell with the display and both encoders on the top face and the Feather stack behind the front face. The front has the connector openings and the left side has the micro-USB opening. The bottom is closed by a lid: two tabs on the front wall engage slots in the lid's front edge, and two M3 countersunk screws go into heat-set inserts in the rear corners.

Export a printable part with:

```
openscad -D 'part="shell"' -o shell.stl case.scad
openscad -D 'part="lid"'   -o lid.stl   case.scad
```

The `shell` and `plate` parts are exported mirrored, so the STLs are ready to slice. Print the shell top face down and the lid outer face down. The `assembly` part (the default) previews everything together in OpenSCAD.

The case is still being iterated through test prints.

---

## License

GPL-3.0, see [LICENSE](LICENSE).

---

## Credits

Created collaboratively by **Scott Ferguson** and **[Claude](https://claude.ai)** (Anthropic), who handled the bulk of the code generation, debugging, and architecture under Scott's direction.
