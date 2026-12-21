# Watch face spec: "Ridge" (digital), v1

A Connect IQ watch face for the Garmin epix (Gen 2). This one spec goes to every harness and model in the bake-off, unchanged.

## 1. Target and toolchain

- **Device:** epix (Gen 2), Connect IQ device id `epix2`. Round 416×416 AMOLED.
- **Language:** Monkey C, latest Connect IQ SDK through SDK Manager. Build with `monkeyc` and test in the Connect IQ simulator.
- **App type:** `watchface`. Nothing is published to the store; it gets sideloaded as a `.prg`.
- **Project layout:** `manifest.xml`, `monkey.jungle`, `source/`, `resources/` (drawables, fonts, strings, properties, settings). Use no third-party libraries.
- **Permissions:** `SensorHistory` for Body Battery and `Positioning` for sunrise/sunset, if the chosen API needs it. Add nothing else.

## 2. Look and feel

- **Dark first.** Pure black background (`0x000000`). On AMOLED, black pixels are off, which saves battery and looks deep.
- **One accent color** chosen in settings (§6). Default is warm amber `0xFFAA00`. Everything else is white, or grey at 2–3 levels.
- **Typography:** one clean geometric family. Use a large custom bitmap font for the time (built with BMFont or similar into `resources/fonts`) and system fonts for the small labels.
- **Calm.** Nothing blinks, and no element moves except the seconds and the wrist-raise animation (§4).

## 3. Layout (high-power / wrist-raise mode)

Coordinates are approximate, with the center at (208, 208).

| Zone | Content | Notes |
|---|---|---|
| Top arc (outer ring, about 10 o'clock to 2 o'clock) | **Sun arc.** A thin grey arc from sunrise to sunset with a small dot for the sun's current position. Sunrise time at the left end, sunset time at the right end. | At night the dot sits below the horizon line and is hidden, and the arc dims. This is the signature element. |
| Upper middle | **Day and date**, e.g. `WED 16 DEC` | Small, grey, all caps. |
| Center | **Time**, `HH:MM` | Large, white. Follows the device's 12/24-hour setting. No leading zero in 12-hour mode. |
| Right of time, small | **Seconds** | Accent color. High-power mode only. |
| Lower left | **Body Battery**: a short vertical bar or ring segment plus a number | Color by level: ≥60 accent, 25–59 grey-white, <25 soft red. |
| Lower right | **Steps**: a number plus a thin progress arc toward the daily goal | When the goal is reached, the arc closes and turns accent. |
| Bottom center | **Heart rate** (current, or last known if older than a minute) and **watch battery %** | Small, grey, with a small icon each. |
| Below date, small (optional) | **Weather**: current temperature plus a one-word condition | Units follow the device. Hide when there's no data. |

Rules:
- If any value is unavailable (null, no location, no history), show `--`. Never crash and never show garbage.
- If sunrise/sunset can't be computed (no location fix yet), hide the sun arc and show `--:--` at both ends.
- Text never touches the round edge. Keep at least an 18 px inset.

## 4. Wrist-raise moment (high-power, about 10 s)

- On `onExitSleep`, the sun dot "slides" along the arc to its current position over about 600 ms, and the steps arc fills to its current value. Use simple timers, and stop all timers on `onEnterSleep`.
- Seconds update once a second only in this mode.

## 5. Always-on mode (low-power, `onEnterSleep`)

This decides whether the face is usable on AMOLED. Follow these rules even if they make the AOD face plain.
- Check `System.getDeviceSettings().requiresBurnInProtection`. When it's true, draw a separate, minimal AOD layout:
  - Time only, in a **thin outline or light-weight** font, grey, smaller than in high-power mode.
  - Date underneath, very small.
  - No seconds, no arcs, no filled shapes.
- **No more than 10% of pixels lit** in any frame.
- **Shift the whole AOD layout every minute** by a few pixels (a small cycle of offsets, e.g. ±4 px in x and y) so that no pixel stays lit for more than 3 minutes.
- Updates happen once a minute only.

## 6. User settings (Garmin Connect app / Express)

- Accent color: Amber (default), Teal, Lime, Ice blue, Rose.
- Show weather: on/off (default on).
- Show seconds: on/off (default on).
- Bottom line: Heart rate + battery (default), Heart rate only, Battery only.

Settings take effect without restarting the face.

## 7. Data sources (suggested APIs; the agent must check them against the SDK docs)

- Time and date: `System.getClockTime()`, `Time.Gregorian.info(Time.now(), Time.FORMAT_MEDIUM)`.
- Body Battery: `SensorHistory.getBodyBatteryHistory({:period => 1})`.
- Steps and goal: `ActivityMonitor.getInfo().steps`, `.stepGoal`.
- Heart rate: `Activity.getActivityInfo().currentHeartRate`, falling back to the latest `ActivityMonitor.getHeartRateHistory` sample.
- Battery: `System.getSystemStats().battery`.
- Sunrise and sunset: `Weather.getSunrise` / `Weather.getSunset` with a location from the current weather conditions or the last known position.
- Weather: `Weather.getCurrentConditions()`.
- 12/24 h and units: `System.getDeviceSettings()`.

## 8. Acceptance tests (pass/fail)

1. Builds with `monkeyc` for `epix2` with no errors and no warnings at the default type-check level.
2. Runs in the simulator with no runtime errors for 10 simulated minutes.
3. **Simulator File > View Screen Heat Map: the 24-hour burn-in test passes** with always-on enabled.
4. With location data removed in the simulator, the face shows `--` / `--:--` and doesn't crash.
5. Switching 12/24 h and metric/statute in the simulator updates the face correctly.
6. Each setting in §6 works.
7. Sideloaded onto the real watch, the face stays visible in always-on mode while being worn.

## 9. Bake-off rules

- Every contestant gets this file plus an empty folder. No hand edits to code; only prompts.
- Allowed help: pasting compiler or simulator errors back, and screenshots.
- Log for each run: harness, model, cost, wall time, number of prompts, and which tests in §8 pass.
- Then score looks from 1 to 5, judged in the simulator side by side.

## Later

- v2: a background service that pulls one or two numbers from the homelab Garmin database (e.g. the strain flag or HRV status) and shows them in the weather slot.
- An analog sibling face using the same sun arc and data zones.
