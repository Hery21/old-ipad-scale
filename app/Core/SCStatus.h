#import <Foundation/Foundation.h>

@interface SCPeer : NSObject {
    NSString *_name, *_fullName, *_address;
    BOOL _online;
    NSDate *_lastSeen;
}
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *fullName;
@property (nonatomic, copy) NSString *address;
@property (nonatomic) BOOL online;
/// When an offline one was last there. Nil if the server does not say.
@property (nonatomic, copy) NSDate *lastSeen;
@end

typedef NS_ENUM(NSInteger, SCState) {
    SCStateStopped,
    SCStateConnecting,
    SCStateNeedsLogin,
    SCStateRunning,
    SCStateFailed,
};

/// What `scale_status` said. See engine/scale.h.
@interface SCStatus : NSObject {
    SCState _state;
    NSString *_message, *_loginURL, *_address, *_name;
    NSArray *_peers;
}
@property (nonatomic) SCState state;
@property (nonatomic, copy) NSString *message;
@property (nonatomic, copy) NSString *loginURL;
@property (nonatomic, copy) NSString *address;
@property (nonatomic, copy) NSString *name;
/// SCPeer objects, those online first.
@property (nonatomic, copy) NSArray *peers;
@end

/// Never nil: anything unreadable is a stopped node.
SCStatus *SCStatusFromJSON(NSData *json);
