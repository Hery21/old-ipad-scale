# Mole

A Tailscale/Headscale client for one **iPad 3 (iOS 9.3.6, 32-bit armv7, jailbroken)**. The official app needs iOS 16 and arm64.

**State (29 Dec 2026):** version 0.2.0 opened on the iPad 3 and passed its self-test there. **Joining a tailnet from it is not proven yet.** On a PC the engine joins a
real Headscale, talks to a current Tailscale node and reconnects after an outage, and its cryptography passes on an emulated iPad CPU.

What it does: joins a tailnet with a sign-in code or an auth key, lists your devices, opens their web pages in its own browser, and gives each
computer an address that Microsoft Remote Desktop on the iPad can use, and offers a local proxy for Safari. It is not a system-wide VPN.

## Build

Once: Theos with the iOS 9.3 SDK and its two fixes (`docs/research.md`), `rustup`, `perl`, `clang`, `llvm`. For the tests also
`gobjc libgnustep-base-dev gnustep-make`, Go, and `pip install unicorn`.

```
engine/build.sh    # the engine; minutes, only after it changed
./deploy.sh        # the app, onto the iPad over USB
```

- [docs/guide.md](docs/guide.md): how to use the app
- [docs/research.md](docs/research.md): Tailscale, Headscale, the possible engines, what was proven
- [docs/ipa-analysis.md](docs/ipa-analysis.md): what is inside the official 1.106.5 app
- [docs/device-checklist.md](docs/device-checklist.md): what to try on the iPad
- [docs/design.md](docs/design.md): the look: a mole and its tunnels
- [docs/plan.md](docs/plan.md): how we build ours, step by step

Do not hand out the IPA: it would need the licence notices of all the libraries in it.

Not affiliated with Tailscale Inc. WireGuard is a registered trademark of Jason A. Donenfeld.
