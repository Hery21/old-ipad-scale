# Look

**The mole, chosen by the user on 28 Dec 2026, together with the name Mole. Built in 0.2.0, not yet seen on the iPad.**

![Mole](mockups/mole.png)

- The home screen is a cut through the ground. Every device is a room at the end of a tunnel; an offline one's tunnel is caved in. The dark hole
  at the end is for whatever else can be done.
- **Since 30 Dec the mole is a miner** (hand-placed pixels, `mockups/src/moles.py`, concept B of `mockups/mole-redesign.png`): the user found the first one looked drawn in Paint.
- The mole has four poses and one dry line for each state; the real reason always follows it (`SCMood`, tested).
- Setup, sign-in, browser, log and pop-ups follow the same rules. iOS keeps the keyboard and the status bar. The log is plain text on purpose.
- Colours, fonts and drawing are in `app/UI/SCArt.m`. The poses and the icon are made by `mockups/src/export.py` from `moles.py`.
- Nothing moves or fades: screens change at once, which also suits the old hardware.

## The three concepts

All follow the user's house style: pixel art with a dark plum outline, deadpan faces, one illustrated part per screen, no gradients or blur.
One art pixel is 2 x 2 points; the icon is 38 x 38 art pixels, exactly 152 on the iPad 3. Type is Galmuri (SIL Open Font License), as in OldTube.
Not used, because other projects have them: computers, TVs, the rabbit, the book.

![Icons beside the apps that are there already](mockups/icons.png)

| | Idea | How the screen shows who is online |
|---|---|---|
| **Fish** | A coelacanth: old, with scales, and thought extinct until one turned up alive. Fits the name OldScale | Online devices swim in light water, the rest lie in the deep |
| **Mole** | A VPN is a tunnel | A tunnel leads to every device; it is caved in where one is offline |
| **Scale** | The name, taken literally: a kitchen scale | Devices are brass weights; missing ones are pale |

![Fish](mockups/fish.png)
![Scale](mockups/scale.png)

The pictures are drawn by `mockups/src/screens.py` (needs Pillow and the Galmuri fonts). The QR codes in them are not real. 
