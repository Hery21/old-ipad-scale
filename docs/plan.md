# Plan

The goal: reach the user's tailnet from the iPad 3. `[x]` done, `[ ]` to do, **(iPad)** needs the device.

Shape: `engine/` (Rust, static library, C functions) → Foundation-only core, tested on Linux → thin UIKit app. Theos, armv7, iOS 9, `.ipa` over USB
with `ideviceinstaller`, as in the other iPad projects.

## M0: Can it be done?

- [x] Analyse the official app and choose an engine
- [x] Engine builds and links for armv7 / iOS 9
- [x] Same engine joins Headscale and talks to a real Tailscale node, on the PC

## M1: Does it run on the iPad?

**Done when:** the iPad shows up in the tailnet and the app shows its 100.x address.

- [ ] Theos app with one screen: control server, auth key, Connect, log. Prefix log lines with `SC`
- [ ] Self-test button: published ChaCha20-Poly1305, X25519, SHA-256 and AES-GCM test vectors, run through the assembly. **Before any real key**
- [ ] **(iPad)** Self-test passes, then join with a one-day, single-use auth key

If the assembly fails, turn it off in `ring.patch` and use plain C, slower. If Rust itself fails on iOS 9, stop and look at MicroLink.

## M2: Useful by itself

- [ ] Engine functions for the app: start, stop, status, peers, open a TCP connection; callbacks for state
- [ ] Sign in with a link shown as a QR code, opened on another device
- [ ] Peer list: name, address, online
- [ ] Open a peer's web pages inside the app
- [ ] iOS network monitor in the engine, for direct connections; tell it about network changes
- [ ] **(iPad)** Speed, memory and battery, direct and relayed

## M3: Reaching other apps

Three ways, cheapest first. Try each as a small experiment before choosing.

1. **Local proxy.** The app listens on 127.0.0.1 and iOS's Wi-Fi proxy setting sends tailnet addresses to it, so Safari works. The app must stay
   alive in the background.
2. **Daemon with a `utun` interface**: a real VPN for every app. Runs as root from a `.deb`; needs a memory-limit entry, routes, and a packet path that
   tailscale-rs does not offer publicly yet.
3. **Packet tunnel extension**, as the official app does. iOS 9 has the API. Unknown: whether AppSync's fake signature gets the entitlement, and
   whether the engine fits the extension's memory limit.
