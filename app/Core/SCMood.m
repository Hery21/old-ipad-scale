#import "SCMood.h"

@implementation SCMood
@synthesize pose = _pose, deed = _deed, title = _title, detail = _detail, deedTitle = _deedTitle;
@end

static SCMood *Mood(SCPose pose, NSString *title, NSString *detail, SCDeed deed,
                    NSString *deedTitle) {
    SCMood *mood = [[SCMood alloc] init];
    mood.pose = pose;
    mood.title = title;
    mood.detail = detail;
    mood.deed = deed;
    mood.deedTitle = deedTitle;
    return mood;
}

SCMood *SCMoodFor(SCStatus *status, SCTest test) {
    if (test == SCTestRunning)
        return Mood(SCPoseDigging, @"Testing its paws.",
                    @"Checking that this iPad encrypts correctly", SCDeedNone, @"");
    if (test == SCTestFailed)
        return Mood(SCPoseRock, @"Hit a rock.", @"The self-test failed, so it will not connect",
                    SCDeedTest, @"Test again");
    NSString *detail;
    switch (status.state) {
    case SCStateRunning:
        detail = [NSString stringWithFormat:@"%@, %@", status.name, status.address];
        return Mood(SCPoseUp, @"The tunnel holds.", detail, SCDeedDisconnect, @"Disconnect");
    case SCStateConnecting:
        detail = status.message.length > 0
                     ? [@"Trying again: " stringByAppendingString:status.message]
                     : @"Connecting, which can take a minute";
        return Mood(SCPoseDigging, @"Digging.", detail, SCDeedDisconnect, @"Stop");
    case SCStateNeedsLogin:
        return Mood(SCPoseWaiting, @"At the entrance.", @"Waiting for your approval",
                    SCDeedDisconnect, @"Stop");
    case SCStateFailed:
        return Mood(SCPoseRock, @"Hit a rock.", status.message, SCDeedConnect, @"Try again");
    case SCStateStopped:
        break;
    }
    return Mood(SCPoseWaiting, @"Taking a nap.", @"Not connected", SCDeedConnect, @"Connect");
}

static NSString *Ago(NSInteger count, NSString *unit) {
    return [NSString
        stringWithFormat:@"seen %ld %@%@ ago", (long)count, unit, count == 1 ? @"" : @"s"];
}

NSString *SCSeenText(NSDate *seen, NSDate *now) {
    if (!seen)
        return @"offline";
    NSInteger minutes = (NSInteger)([now timeIntervalSinceDate:seen] / 60), hours = minutes / 60,
              days = hours / 24;
    if (minutes < 1)
        return @"seen just now";
    if (hours < 1)
        return Ago(minutes, @"minute");
    if (days < 1)
        return Ago(hours, @"hour");
    if (days == 1)
        return @"seen yesterday";
    return days < 14 ? Ago(days, @"day") : Ago(days / 7, @"week");
}
