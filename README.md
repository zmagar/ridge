# Ridge

A clean digital watch face for the Garmin epix (Gen 2), written in Monkey C for Connect IQ. An arc across the top shows where the sun is between sunrise and sunset.

<p>
  <img src="docs/ridge.png" width="300" alt="Ridge with the wrist raised">
  <img src="docs/ridge-always-on.png" width="300" alt="Ridge in always-on mode">
</p>

*Simulator screenshots: wrist raised (left) and always-on mode (right).*

## Features

- **Sun arc** with sunrise and sunset times and a dot for the sun's current position.
- **Edge gauges** for Body Battery and progress toward the daily step goal.
- **At a glance:** date, weather, heart rate and watch battery.
- **Wake animation:** the sun dot and gauges move into place when you raise your wrist.
- **Always-on mode** with thin digits that shift every minute to protect the AMOLED display.
- **Settings on the watch:** five accent colors, weather and seconds on or off, and a choice of what the bottom line shows.

## Testing

- **Burn-in:** Garmin's 24-hour simulator test passes with peak luminance of 2.21%. The limit is 10%.
- **Missing data:** without weather or location, the arc and weather disappear and the times show `--:--`.
- **On the watch:** I tested it on my own epix.

Testing on the real watch mattered. The first version passed every simulator check, but on my wrist it used only the middle of the screen and the always-on time was too small. I had the layout moved out to the edge and doubled the size of the always-on digits. [SPEC.md](SPEC.md) is the original brief, so it describes the first layout.

## How it was built

This was an AI-assisted project. I worked from a written spec ([SPEC.md](SPEC.md)) and a set of rules for the coding agent ([AGENTS.md](AGENTS.md)). I used Claude to draft the spec and review results, and OpenAI Codex to write the code in small steps. I decided what the face should do, tested each step and controlled every commit.

## Build

You need the [Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/), the epix (Gen 2) device files and your own developer key, saved as `developer_key.der` in this folder. The key is git-ignored.

```powershell
monkeyc -d epix2 -f monkey.jungle -o bin\Ridge.prg -y developer_key.der -w
```

`run.ps1` builds the face and loads it into a running simulator. To install it on a watch, connect the watch by USB and copy `bin\Ridge.prg` to `GARMIN\Apps`.

Only the epix (Gen 2) is supported.

## Related

[Spoke](https://github.com/zmagar/spoke) is my second face: denser, with eight slots you can configure on the watch.

---

Not affiliated with or endorsed by Garmin.
