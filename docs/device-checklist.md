# Device checklist

What was seen on the iPad. ☐ not yet, ☑ seen working (date, version), ✗ broken.
First run: 29 Dec 2026, version 0.2.0. Log: `idevicesyslog --syslog-relay -m 'SC '`. Crashes: `idevicecrashreport -e -k <dir>`.

## First run (0.2.0), in this order

1. ☑ (29 Dec, 0.2.0) The app opens, and shows "Testing its paws.".
2. ☑ (29 Dec, 0.2.0) The self-test passes, all 14 checks, in about a third of a second. Note the times: they are the first speed figures. If the app disappears, the last `self-test:` line in the log names
   the check that did it. **Until this passes the app refuses to connect.**
3. ☑ (29 Dec, 0.3.3) Connect: a QR code appears. Scan it with the phone, approve the iPad. The code goes away and "The tunnel holds." shows a 100.x address.
4. ☑ (29 Dec, 0.3.3) The iPad is listed on the Tailscale admin page.
5. ☐ The devices are listed, those online first; the tunnels of offline ones are caved in and say when they were last seen.
6. ☐ A device's room, then "Web page", opens its page. Try "Dig to an address" with `name:port` too.

## Then

7. ☐ Disconnect, connect: no sign-in needed. The same after quitting the app.
8. ☐ Turn Wi-Fi off and on: it reconnects by itself within a minute.
9. ☐ Go to another app for ten minutes and come back: it reconnects (background setting off).
10. ☐ On another device `tailscale ping <iPad>`: direct, or through a relay (DERP)?
11. ☐ Background setting on: still connected after half an hour in another app. Battery used?
12. ☐ Guide, "Use Safari": does iOS 9 accept a proxy file from 127.0.0.1? Does Safari open a device by name, and other sites as before?
13. ☐ Auth key sign-in, with a one-day, single-use key.
14. ☐ The look: the pixels are square and even, text is not cut off, and nothing overlaps, in portrait and landscape. The screens were never seen
    before this: on the PC they were only compiled.
15. ☐ (0.2.1) Guide: every topic opens, scrolls, and shows no cut-off text.
16. ☐ (0.2.1) A double tap on Connect does not stop it.
17. ☑ (29 Dec, told by the user) Microsoft Remote Desktop on the iPad controls a computer on the same network, without Mole.
18. ☑ (30 Dec, 0.3.3) Through Mole, the iPad controls the Ubuntu desktop (Desktop Sharing), once the shared screen is 1024x768. ☐ Away from the home network. ☐ Is it quick enough?
19. ☐ (0.3.0) Mole stays connected for half an hour behind Remote Desktop, also when that plays sound.

## Measured

Self-test, 0.2.0, 29 Dec, milliseconds: clocks 34, threads 27, panic recovery 5, async runtime 108, ChaCha20-Poly1305 27, AES-128-GCM 24, AES-256-GCM 27,
SHA-256 3, SHA-384 5, SHA-512 5, X25519 12, ECDSA P-256 14, ECDSA P-384 51, RSA 1. The ChaCha20 check encrypts once and decrypts twice about 70 KB, so roughly
7 MB per second with one core, mostly in small packets.
