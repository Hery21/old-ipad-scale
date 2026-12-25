# The official Tailscale app, 1.106.5

Static analysis of the user's decrypted IPA, 25 Dec 2026. Nothing was run. Tools: REA 7.2.0 (`inspect-go-binary`), `llvm-objdump`,
`strings`. REA's decompiler needs Ghidra, which was not available, so **no functions were decompiled**: names and metadata only.

## It cannot be patched to run on the iPad 3

| | Official app | iPad 3 |
|---|---|---|
| CPU | arm64 only, all six binaries | armv7 |
| Minimum iOS | 16.0 | 9.3.6 |
| UI | Swift, Combine, WidgetKit, App Intents | none of these exist |
| VPN engine | Go 1.27.4 | Go dropped 32-bit iOS in 1.15 |

There is no 32-bit code inside to rescue. "Rebuilding" means a new app around an open engine. That is less bad than it sounds,
because the important part is open source.

## What is inside

| Part | Size | Job | Open source? |
|---|---|---|---|
| `IPNExtension.appex` | 22 MB | the VPN: a packet tunnel extension with the Go engine | engine yes, bridge and Swift no |
| `Tailscale` | 4.4 MB | the screens (Swift) | no |
| Drive, Drive-UI, Share, Widgets | 2 MB | Taildrive, Taildrop, widgets | no |

The engine is the public Go module `tailscale.com v1.106.5`, built as a C archive (`-buildmode=c-archive`, `GOOS=ios`) with 30 listed
dependencies, among them `tailscale/wireguard-go` and `gvisor`. The build also leaves features out (`ts_omit_acme`, `ts_omit_webclient`,
`ts_omit_cachenetmap`).

## How the two halves talk

Swift calls about 20 exported Go functions, and hands Go callbacks for what only iOS can do. By name:

- life cycle: `goRunBackend`, `goStopTunnel`, `goNetworkUpdate`
- state storage: `goRegisterPrefsLoad`, `goRegisterPrefsSave`, Secure Enclave handlers
- status to the UI: `goSetupNotify`; logs: `goSetupLogs`, `goLog`
- network: `goRegisterProxyQuery`, `goRegisterDNSCacheFlush`; a `networkExtensionSetter` applies DNS and routes through iOS

The strings `Choosing from multiple utun candidates` and `Discovered utun candidate - fd:` suggest that the extension finds the tunnel's
file descriptor itself, so packets need not pass through Swift.

## What we take from it (ideas only)

1. The same split: engine as a C library, thin native shell, few functions, callbacks for storage and network changes.
2. Tell the engine when the network changes (Wi-Fi to cellular), rather than letting it poll.
3. A **custom control server** field. The official app has one (`CustomCoordinationServerView`), so Headscale works with it too.
4. Sign-in both ways: an auth key, or a login link.

Left out: Taildrive, Taildrop, widgets, Siri, tailnet lock, MDM.
