#import <Foundation/Foundation.h>

/// To the system log, with "SC " before it, and to the log screen. From any thread.
void SCLog(NSString *format, ...) NS_FORMAT_FUNCTION(1, 2);
/// The last few hundred lines.
NSString *SCLogText(void);
