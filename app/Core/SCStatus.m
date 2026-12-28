#import "SCStatus.h"

@implementation SCPeer
@synthesize name = _name, fullName = _fullName, address = _address, online = _online,
            lastSeen = _lastSeen;
@end

@implementation SCStatus
@synthesize state = _state, message = _message, loginURL = _loginURL, address = _address,
            name = _name, peers = _peers;
@end

static NSString *Text(NSDictionary *from, NSString *key) {
    id value = [from objectForKey:key];
    return [value isKindOfClass:[NSString class]] ? value : @"";
}

static SCState StateFromName(NSString *name) {
    NSArray *names = @[ @"stopped", @"connecting", @"needs_login", @"running", @"failed" ];
    NSUInteger index = [names indexOfObject:name];
    return index == NSNotFound ? SCStateStopped : (SCState)index;
}

SCStatus *SCStatusFromJSON(NSData *json) {
    id root = json ? [NSJSONSerialization JSONObjectWithData:json options:0 error:NULL] : nil;
    if (![root isKindOfClass:[NSDictionary class]])
        root = @{};
    NSMutableArray *peers = [NSMutableArray array];
    id list = [root objectForKey:@"peers"];
    if ([list isKindOfClass:[NSArray class]]) {
        for (id entry in list) {
            if (![entry isKindOfClass:[NSDictionary class]])
                continue;
            SCPeer *peer = [[SCPeer alloc] init];
            peer.name = Text(entry, @"name");
            peer.fullName = Text(entry, @"full_name");
            peer.address = Text(entry, @"address");
            id online = [entry objectForKey:@"online"];
            peer.online = [online isKindOfClass:[NSNumber class]] && [online boolValue];
            id seen = [entry objectForKey:@"last_seen"];
            if ([seen isKindOfClass:[NSNumber class]])
                peer.lastSeen = [NSDate dateWithTimeIntervalSince1970:[seen doubleValue]];
            [peers addObject:peer];
        }
    }
    SCStatus *status = [[SCStatus alloc] init];
    status.state = StateFromName(Text(root, @"state"));
    status.message = Text(root, @"message");
    status.loginURL = Text(root, @"login_url");
    status.address = Text(root, @"address");
    status.name = Text(root, @"name");
    status.peers = peers;
    return status;
}
