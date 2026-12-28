#import "SCStatus.h"

/// The mole's pictures, Resources/mole-*.png.
typedef NS_ENUM(NSInteger, SCPose) { SCPoseUp, SCPoseDigging, SCPoseWaiting, SCPoseRock };

/// What the button beside the mole does.
typedef NS_ENUM(NSInteger, SCDeed) { SCDeedNone, SCDeedConnect, SCDeedDisconnect, SCDeedTest };

typedef NS_ENUM(NSInteger, SCTest) { SCTestRunning, SCTestFailed, SCTestPassed };

/// How the mole shows the state of things: one dry line, then what is really going on.
@interface SCMood : NSObject {
    SCPose _pose;
    SCDeed _deed;
    NSString *_title, *_detail, *_deedTitle;
}
@property (nonatomic) SCPose pose;
@property (nonatomic) SCDeed deed;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *deedTitle;
@end

SCMood *SCMoodFor(SCStatus *status, SCTest test);

/// "seen yesterday". `seen` may be nil.
NSString *SCSeenText(NSDate *seen, NSDate *now);
