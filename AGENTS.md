# AGENTS.md — Ridge watch face

Build the Connect IQ watch face described in `SPEC.md`. SPEC.md is the source of truth; if this file and SPEC.md disagree, SPEC.md wins.

## Environment

- Windows 11, PowerShell. Connect IQ SDK installed via SDK Manager. `monkeyc`, `monkeydo` and `connectiq` are on PATH (if not, the SDK is under `%APPDATA%\Garmin\ConnectIQ\Sdks\`).
- Target device id: `epix2`. Device files are already downloaded.
- Developer key: `developer_key.der` in the repo root. It is git-ignored. Never print, copy or regenerate it.

## Build

```
monkeyc -d epix2 -f monkey.jungle -o bin\Ridge.prg -y developer_key.der -w
```

A task is not done until this command exits 0 with no warnings. Paste the actual final lines of its output in your summary.

## Run in the simulator

```
connectiq
monkeydo bin\Ridge.prg epix2
```

You may start the simulator and load the build, but you cannot see it. The human will paste errors and screenshots back. Do not claim something "looks right" or "passes the heat map"; say what you changed and what the human should check.

## Rules

- Work in small steps. After each step, build, then stop and summarize: files changed, build output, what to check in the simulator.
- Check every Toybox API you use against the SDK's own docs (`<sdk>/doc/` or `<sdk>/bin/api.mir`) before using it. Do not guess API names or signatures. If an API is missing on `epix2`, say so and propose an alternative.
- Every sensor read can return null. Handle it and show `--` as SPEC.md §3 says.
- Keep `onUpdate` cheap: no allocations of large objects per frame, no layouts rebuilt every second.
- Always-on mode (SPEC.md §5) is a hard requirement, not polish.
- Do not commit. Do not push. The human reviews the diff and commits.
- Do not add dependencies, and do not touch files outside this folder.

## Order of work

1. Skeleton: manifest (epix2, watchface, required permissions), jungle, an empty view that draws the time. Build.
2. Full high-power layout from SPEC.md §3 with real data and null handling.
3. Always-on layout and pixel shifting (§5).
4. Wrist-raise animation (§4).
5. Settings (§6).
6. Go through the acceptance tests in §8 and list which ones the human must verify.
