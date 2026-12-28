#import <UIKit/UIKit.h>

/// Tells something, over the whole screen, until OK.
void SCTell(NSString *title, NSString *text);
/// Asks for one line of text. `done` is called after OK, not after Cancel.
void SCAsk(NSString *title, NSString *help, NSString *text, void (^done)(NSString *answer));
