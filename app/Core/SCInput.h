#import <Foundation/Foundation.h>

extern NSString *const SCTailscaleServer;

/// The control server the user typed, as an https address. Empty means Tailscale's own. Nil if it
/// cannot be used: the engine takes the server's key over https only.
NSString *SCServerFromText(NSString *text);

/// A name other devices can use: small letters, digits and dashes. Never empty.
NSString *SCHostnameFromText(NSString *text);

/// What to open for something typed in the address field. "nas:8080" is http://nas:8080. Nil if it
/// is no address.
NSURL *SCPageFromText(NSString *text);

/// Whether the proxy must fetch from this host. `peers` are SCPeer objects.
BOOL SCIsTailnetHost(NSString *host, NSArray *peers);

/// A free port on this iPad for a bridge to another computer. `bridges` has the ports in use, by
/// the computer's full name.
NSInteger SCFreeBridgePort(NSDictionary *bridges);

/// The settings for `scale_start`. The key and the bridges may be nil. Bridges lead to the remote
/// desktop port.
NSData *SCEngineSettings(NSString *keyFile, NSString *server, NSString *hostname, NSString *authKey,
                         NSInteger proxyPort, NSDictionary *bridges);
