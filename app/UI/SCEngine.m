#import "SCEngine.h"

#import "SCInput.h"
#import "SCLog.h"
#import "SCMood.h"
#import "SCSettings.h"
#import "scale.h"

NSString *const SCStatusDidChangeNotification = @"SCStatusDidChange";
const NSInteger SCProxyPort = 8055;

/// Seconds between two looks that mean iOS had stopped us. The engine's connections are dead then.
static const NSTimeInterval LongestPause = 20;

static void LogLine(const char *line) {
    SCLog(@"engine: %@", @(line) ?: @"?");
}

@interface SCEngine ()
@property (atomic, strong) SCStatus *status;
@end

@implementation SCEngine {
    dispatch_queue_t _queue; // everything that touches the engine, because it can block
    dispatch_source_t _timer;
    NSData *_lastStatus;
    NSDate *_lastLook;
    NSString *_lastMood;
    BOOL _runs;
}

+ (instancetype)shared {
    static SCEngine *shared;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        shared = [[self alloc] init];
    });
    return shared;
}

- (instancetype)init {
    self = [super init];
    if (!self)
        return nil;
    scale_set_log(LogLine);
    _status = SCStatusFromJSON(nil);
    _queue = dispatch_queue_create("engine", DISPATCH_QUEUE_SERIAL);
    _timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, _queue);
    dispatch_source_set_timer(_timer, DISPATCH_TIME_NOW, NSEC_PER_SEC, NSEC_PER_SEC / 5);
    __weak SCEngine *weakSelf = self;
    dispatch_source_set_event_handler(_timer, ^{
        [weakSelf look];
    });
    dispatch_resume(_timer);
    return self;
}

- (void)connectWithAuthKey:(NSString *)authKey {
    if (!SCSettings.selfTestPassed)
        return;
    SCSettings.connects = YES;
    NSString *server = SCSettings.server, *hostname = SCSettings.hostname;
    SCLog(@"connecting to %@ as %@", server, hostname);
    dispatch_async(_queue, ^{
        [self startWithServer:server hostname:hostname authKey:authKey];
    });
}

- (void)disconnect {
    SCSettings.connects = NO;
    SCLog(@"disconnecting");
    dispatch_async(_queue, ^{
        self->_runs = NO;
        scale_stop();
        [self look];
    });
}

- (void)runSelfTest:(void (^)(NSString *))done {
    dispatch_async(_queue, ^{
        char *text = scale_selftest();
        NSString *report = @(text) ?: @"FAIL no report";
        scale_free(text);
        SCLog(@"self-test:\n%@", report);
        dispatch_async(dispatch_get_main_queue(), ^{
            SCSettings.selfTestPassed =
                report.length > 0 && [report rangeOfString:@"FAIL"].location == NSNotFound;
            done(report);
        });
    });
}

#pragma mark - On the queue

- (void)startWithServer:(NSString *)server
               hostname:(NSString *)hostname
                authKey:(NSString *)authKey {
    NSData *settings = SCEngineSettings([self keyFileForServer:server], server, hostname, authKey,
                                        SCProxyPort, SCSettings.bridges);
    NSString *json = [[NSString alloc] initWithData:settings encoding:NSUTF8StringEncoding];
    _runs = scale_start(json.UTF8String);
    if (!_runs)
        SCLog(@"the engine did not start");
    [self look];
}

/// The node's private keys, one file per server. Not in backups, and unreadable until the iPad was
/// unlocked once.
- (NSString *)keyFileForServer:(NSString *)server {
    NSFileManager *files = [NSFileManager defaultManager];
    NSURL *support = [files URLsForDirectory:NSApplicationSupportDirectory
                                   inDomains:NSUserDomainMask]
                         .firstObject;
    NSURL *folder = [support URLByAppendingPathComponent:@"nodes" isDirectory:YES];
    [files createDirectoryAtURL:folder
        withIntermediateDirectories:YES
                         attributes:@{
                             NSFileProtectionKey :
                                 NSFileProtectionCompleteUntilFirstUserAuthentication
                         }
                              error:NULL];
    [folder setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:NULL];
    NSString *name =
        [server stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet
                                                                       alphanumericCharacterSet]];
    return [folder URLByAppendingPathComponent:[name stringByAppendingString:@".json"]].path;
}

- (void)look {
    NSDate *now = [NSDate date];
    BOOL wasStopped = _lastLook && [now timeIntervalSinceDate:_lastLook] > LongestPause;
    _lastLook = now;
    if (wasStopped && _runs) {
        SCLog(@"iOS had stopped the app: connecting again");
        [self startWithServer:SCSettings.server hostname:SCSettings.hostname authKey:nil];
        return;
    }

    char *text = scale_status();
    NSData *json = [NSData dataWithBytes:text length:strlen(text)];
    scale_free(text);
    if ([json isEqualToData:_lastStatus])
        return;
    _lastStatus = json;
    SCStatus *status = SCStatusFromJSON(json);
    SCMood *mood = SCMoodFor(status, SCTestPassed);
    NSString *line = [NSString stringWithFormat:@"%@ %@", mood.title, mood.detail];
    if (![line isEqualToString:_lastMood])
        SCLog(@"%@", line);
    _lastMood = line;
    dispatch_async(dispatch_get_main_queue(), ^{
        self.status = status;
        [[NSNotificationCenter defaultCenter] postNotificationName:SCStatusDidChangeNotification
                                                            object:self];
    });
}

@end
