# Device checklist

What was seen on the iPad. ☐ not yet, ☑ seen working (date, version), ✗ broken.
Nothing here has been run yet. Log: `idevicesyslog --syslog-relay -m 'SC '`. Crashes: `idevicecrashreport -e -k <dir>`.

## First run (0.2.0), in this order

1. ☐ The app opens, and shows "Testing its paws.".
2. ☐ The self-test passes. Note the times: they are the first speed figures. If the app disappears, the last `self-test:` line in the log names
   the check that did it. **Until this passes the app refuses to connect.**
3. ☐ Connect: a QR code appears. Scan it with the phone, approve the iPad. The code goes away and "The tunnel holds." shows a 100.x address.
4. ☐ The iPad is listed on the Tailscale admin page.
5. ☐ The devices are listed, those online first; the tunnels of offline ones are caved in and say when they were last seen.
6. ☐ Tapping a device that has a web page opens it. Try "Dig to an address" with `name:port` too.

## Then

7. ☐ Disconnect, connect: no sign-in needed. The same after quitting the app.
8. ☐ Turn Wi-Fi off and on: it reconnects by itself within a minute.
9. ☐ Go to another app for ten minutes and come back: it reconnects (background setting off).
10. ☐ On another device `tailscale ping <iPad>`: direct, or through a relay (DERP)?
11. ☐ Background setting on: still connected after half an hour in another app. Battery used?
12. ☐ "Safari": does iOS 9 accept a proxy file from 127.0.0.1? Does Safari open a device by name, and other sites as before?
13. ☐ Auth key sign-in, with a one-day, single-use key.
14. ☐ The look: the pixels are square and even, text is not cut off, and nothing overlaps, in portrait and landscape. The screens were never seen
    before this: on the PC they were only compiled.
