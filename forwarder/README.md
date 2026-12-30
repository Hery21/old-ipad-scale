# MoleForward

Remote Desktop from a Windows PC **without Tailscale** to the computers in your tailnet. One `.exe` with Tailscale's own open source inside
([`tsnet`](https://pkg.go.dev/tailscale.com/tsnet)): no installer, no driver, no administrator.

**State:** the Linux build passes `interop.sh` on a PC. The `.exe` is built but **not yet seen working on Windows**.

## Use

1. On the computers you want to control: Tailscale is running, and Remote Desktop is on. Windows Home cannot be controlled.
2. Download [MoleForward.zip](MoleForward.zip), choose Extract All, and open `MoleForward.exe` from the extracted folder.
3. Open the link it shows and sign in with the same account.
4. It prints a list, such as `127.0.0.1:3390 -> win10...`. Type that address into Remote Desktop Connection. Keep the window open.

It writes the list to `MoleForward.txt` next to it on the first start. Edit that to add a computer or another port:

```
3390 win10
3391 ubuntu
2222 ubuntu:22
```

The next start does not ask you to sign in again. `-server https://...` uses your own Headscale, `-v` shows what Tailscale does.

**To undo it:** close it, delete the `.exe`, the list and `%AppData%\MoleForward`, and remove the PC (`...-forward`) from your tailnet.

## Know this

- While it is open, every program on this PC can reach the listed ports. Other computers cannot.
- `%AppData%\MoleForward` holds this PC's key. Do not share it.
- It sends no logs to Tailscale. It does not update itself: raise `tailscale.com` in `go.mod` and build again.
- Hand out the zip, not the `.exe` alone: it carries the licence notices of the libraries in it.

## Build

`./build.sh` makes `out/MoleForward.exe`, on any system with Go. `./package.sh` puts it in the zip with the licences. `./interop.sh` tests the Linux build against a real Headscale and peer.
