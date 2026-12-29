#import "SCSettings.h"

#import "SCInput.h"

static NSUserDefaults *Defaults(void) {
    return [NSUserDefaults standardUserDefaults];
}

@implementation SCSettings

+ (NSString *)server {
    return SCServerFromText([Defaults() stringForKey:@"Server"]) ?: SCTailscaleServer;
}
+ (void)setServer:(NSString *)server {
    [Defaults() setObject:server forKey:@"Server"];
}

+ (NSString *)hostname {
    return SCHostnameFromText([Defaults() stringForKey:@"Hostname"]);
}
+ (void)setHostname:(NSString *)hostname {
    [Defaults() setObject:hostname forKey:@"Hostname"];
}

+ (NSDictionary *)bridges {
    return [Defaults() dictionaryForKey:@"Bridges"] ?: @{};
}
+ (void)setBridges:(NSDictionary *)bridges {
    [Defaults() setObject:bridges forKey:@"Bridges"];
}

+ (BOOL)connects {
    return [Defaults() boolForKey:@"Connects"];
}
+ (void)setConnects:(BOOL)connects {
    [Defaults() setBool:connects forKey:@"Connects"];
}

+ (BOOL)runsInBackground {
    return [Defaults() boolForKey:@"RunsInBackground"];
}
+ (void)setRunsInBackground:(BOOL)runs {
    [Defaults() setBool:runs forKey:@"RunsInBackground"];
}

+ (NSString *)appVersion {
    return [NSBundle mainBundle].infoDictionary[@"CFBundleVersion"];
}
+ (BOOL)selfTestPassed {
    return [[Defaults() stringForKey:@"SelfTestPassed"] isEqualToString:[self appVersion]];
}
+ (void)setSelfTestPassed:(BOOL)passed {
    [Defaults() setObject:passed ? [self appVersion] : nil forKey:@"SelfTestPassed"];
}

@end
