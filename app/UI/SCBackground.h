#import <Foundation/Foundation.h>

/// Keeps the app running behind others by playing silence, if the user wants that. iOS allows no
/// other way without a VPN extension. Call it after the setting or the state changed.
void SCUpdateBackground(void);
