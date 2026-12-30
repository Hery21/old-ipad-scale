# Plan

The goal: reach the user's tailnet from the iPad 3. `[x]` done, `[ ]` to do, **(iPad)** needs the device.

Shape: `engine/` (Rust, static library, C functions) → Foundation-only core, tested on Linux → thin UIKit app. Theos, armv7, iOS 9, `.ipa` over USB
with `ideviceinstaller`, as in the other iPad projects.

## M0: Can it be done?

- [x] Analyse the official app and choose an engine
- [x] Engine builds and links for armv7 / iOS 9
- [x] Same engine joins Headscale and talks to a real Tailscale node, on the PC

Core rules (the tests run on GNUstep without ARC): only Foundation, no blocks, no `array[i]`, `dict[key]`, `@YES` or `@(n)`; instance variables
in the `@interface`, and `@synthesize`.

## M1: Does it run on the iPad?

**Done when:** the iPad shows up in the tailnet and the app shows its 100.x address.

- [x] Theos app: server, auth key, Connect, log with `SC` in front
- [x] Self-test of the cryptography, clocks, threads, panic recovery and async runtime. The app does not connect before it passed
- [x] The crypto part passes on an emulated Cortex-A9, with the iPad's own machine code (`engine/emulate.py`)
- [x] **(iPad)** Steps 1 to 4 of the [checklist](device-checklist.md)

If a check of the assembly fails, turn it off in `ring.patch` and use plain C, slower. If Rust itself fails on iOS 9, stop and look at MicroLink.

## M2: Useful by itself

- [x] Engine: start, stop, status, peers; reconnects by itself; proxy on 127.0.0.1
- [x] Sign in with a link shown as a QR code
- [x] Device list: name, address, online
- [x] Browser inside the app that reaches the tailnet
- [x] iOS network monitor in the engine, for direct connections
- [ ] **(iPad)** The rest of the checklist, with speed, memory and battery, direct and relayed
- [x] The look, chosen by the user on 28 Dec: the mole. New name: Mole. All screens and pop-ups, and the icon
- [ ] **(iPad)** The look, judged on the real screen: is the pixel type easy to read?

## M2b: Remote desktop, what the user wants the app for

- [x] Bridges: a fixed port on 127.0.0.1 for each computer leads to its port 3389 through the tailnet. Tested on the PC with 4 MB both ways at once
- [x] A page for each device: remote desktop, web page
- [ ] **(iPad)** Control Ubuntu and Windows with Microsoft Remote Desktop through Mole

## M2c: Remote desktop from a Windows PC without Tailscale

- [x] `forwarder/`: one program with Tailscale inside (`tsnet`), ports on 127.0.0.1 as in M2b. The Linux build is tested on the PC
- [ ] Seen on Windows 11: sign in, then control Windows 10 and Ubuntu

## M3: Reaching other apps

Three ways, cheapest first. Try each as a small experiment before choosing.

1. **Local proxy.** Built, not tried: the app serves `http://127.0.0.1:8055/proxy.pac` for iOS's Wi-Fi proxy setting, so Safari works. The app stays
   alive in the background by playing silence, if the user turns that on.
2. **Daemon with a `utun` interface**: a real VPN for every app. Runs as root from a `.deb`; needs a memory-limit entry, routes, and a packet path that
   tailscale-rs does not offer publicly yet.
3. **Packet tunnel extension**, as the official app does. iOS 9 has the API. Unknown: whether AppSync's fake signature gets the entitlement, and
   whether the engine fits the extension's memory limit.
