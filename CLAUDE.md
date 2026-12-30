# Mole (repository old-ipad-scale)

Tailscale/Headscale client for the user's own **iPad 3 (A5X, armv7, 1 GB, iOS 9.3.6, jailbroken, AppSync)**. Objective-C and
UIKit built on Linux with Theos, around a Rust engine (`engine/`). Read `docs/plan.md` (progress lives in its checkboxes), then
`docs/research.md`. Device, USB and Theos facts: `../reader-ipad3/docs/environment.md`.

## Commands

- `./check.sh`: format, core tests, engine tests, emulator. Before every commit.
- `./deploy.sh`: build the app and install it over USB. `THEOS=~/theos make clean package` only builds.
- `engine/build.sh`: engine for the iPad, `engine/out/libscale_engine.a`, plus a link check. Settings are in its header.
- `engine/vendor.sh`: recreate `engine/vendor/` after changing `engine/patches/`.
- `engine/emulate.py`: the crypto self-test on an emulated armv7 CPU, from `engine/out/scale-probe`.
- `engine/interop/run.sh`: the engine against a real Headscale and Tailscale peer on this PC. Run after any engine change.
- `forwarder/build.sh`: `MoleForward.exe` for Windows, with its tests. `forwarder/interop.sh`: its Linux build against a real Headscale and peer.

## Layout

`forwarder/` Go, for Windows, separate from the app · `engine/` Rust, C interface in `scale.h` · `app/Core` logic, tested in `app/Tests` · `app/UI` screens, `SCEngine` wraps the C interface · classes start with `SC`. The look: `docs/design.md`, `SCArt`;
pictures come from `docs/mockups/src/export.py`. The app was called OldScale until 0.1.0.

## Rules

- A step on the iPad counts only when `docs/device-checklist.md` says so. The version goes up in `Info.plist` (twice) and `control`.

- Say "built", "tested on the PC" or "seen on the iPad", never one for another.
- Test first for our own logic. Logic in a Foundation-only core that is tested on Linux; UI stays thin.
- Least code that works. Engine changes are small patches in `engine/patches/`, so new releases stay easy to take.
- Clean room: nothing copied from the official app's closed parts. Engine code is BSD-3: keep its licence and notices.
- This repository is public: no IPAs, auth keys, node keys, tailnet names, IP addresses, device IDs or logs with them.
- Never enable `insecure-*` crate features outside `engine/interop`.
- Commits: `type: what changed` (`feat fix refactor test build docs chore`).
