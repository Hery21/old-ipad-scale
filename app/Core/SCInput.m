#import "SCInput.h"

#import "SCStatus.h"

NSString *const SCTailscaleServer = @"https://controlplane.tailscale.com";

static NSString *Trimmed(NSString *text) {
    return [text ? text : @""
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

NSString *SCServerFromText(NSString *text) {
    text = Trimmed(text);
    if (text.length == 0)
        return SCTailscaleServer;
    if ([text rangeOfString:@"://"].location == NSNotFound)
        text = [@"https://" stringByAppendingString:text];
    while ([text hasSuffix:@"/"])
        text = [text substringToIndex:text.length - 1];
    NSURL *url = [NSURL URLWithString:text];
    BOOL usable = [url.scheme.lowercaseString isEqualToString:@"https"] && url.host.length > 0;
    return usable ? text : nil;
}

NSString *SCHostnameFromText(NSString *text) {
    NSMutableString *name = [NSMutableString string];
    text = Trimmed(text).lowercaseString;
    for (NSUInteger i = 0; i < text.length && name.length < 63; i++) {
        unichar c = [text characterAtIndex:i];
        if ((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9'))
            [name appendFormat:@"%C", c];
        else if (name.length > 0 && ![name hasSuffix:@"-"])
            [name appendString:@"-"];
    }
    if ([name hasSuffix:@"-"])
        [name deleteCharactersInRange:NSMakeRange(name.length - 1, 1)];
    return name.length > 0 ? name : @"ipad3";
}

NSURL *SCPageFromText(NSString *text) {
    text = Trimmed(text);
    if (text.length == 0 ||
        [text rangeOfCharacterFromSet:[NSCharacterSet whitespaceCharacterSet]].location !=
            NSNotFound)
        return nil;
    if ([text rangeOfString:@"://"].location == NSNotFound)
        text = [@"http://" stringByAppendingString:text];
    NSURL *url = [NSURL URLWithString:text];
    NSString *scheme = url.scheme.lowercaseString;
    BOOL usable = ([scheme isEqualToString:@"http"] || [scheme isEqualToString:@"https"]) &&
                  url.host.length > 0;
    return usable ? url : nil;
}

BOOL SCIsTailnetHost(NSString *host, NSArray *peers) {
    host = host.lowercaseString;
    if ([host hasSuffix:@"."])
        host = [host substringToIndex:host.length - 1];
    if (host.length == 0)
        return NO;
    for (SCPeer *peer in peers)
        if ([host isEqualToString:peer.name] || [host isEqualToString:peer.fullName])
            return YES;
    // 100.64.0.0/10
    NSArray *parts = [host componentsSeparatedByString:@"."];
    if (parts.count != 4)
        return NO;
    for (NSString *part in parts) {
        NSCharacterSet *others =
            [[NSCharacterSet characterSetWithCharactersInString:@"0123456789"] invertedSet];
        if (part.length == 0 || part.length > 3 ||
            [part rangeOfCharacterFromSet:others].location != NSNotFound)
            return NO;
        if (part.integerValue > 255)
            return NO;
    }
    NSInteger second = [[parts objectAtIndex:1] integerValue];
    return [[parts objectAtIndex:0] integerValue] == 100 && second >= 64 && second <= 127;
}

static const NSInteger RemoteDesktopPort = 3389;

NSInteger SCFreeBridgePort(NSDictionary *bridges) {
    NSArray *used = [bridges allValues];
    NSInteger port = RemoteDesktopPort + 1;
    while ([used containsObject:[NSNumber numberWithInteger:port]])
        port++;
    return port;
}

NSData *SCEngineSettings(NSString *keyFile, NSString *server, NSString *hostname, NSString *authKey,
                         NSInteger proxyPort, NSDictionary *bridges) {
    NSMutableArray *list = [NSMutableArray array];
    for (NSString *host in bridges) {
        NSMutableDictionary *bridge = [NSMutableDictionary dictionary];
        [bridge setObject:host forKey:@"host"];
        [bridge setObject:[bridges objectForKey:host] forKey:@"port"];
        [bridge setObject:[NSNumber numberWithInteger:RemoteDesktopPort] forKey:@"to"];
        [list addObject:bridge];
    }
    NSMutableDictionary *settings = [NSMutableDictionary dictionary];
    [settings setObject:keyFile forKey:@"key_file"];
    [settings setObject:server forKey:@"control_url"];
    [settings setObject:hostname forKey:@"hostname"];
    [settings setObject:[NSNumber numberWithInteger:proxyPort] forKey:@"proxy_port"];
    [settings setObject:list forKey:@"bridges"];
    authKey = Trimmed(authKey);
    if (authKey.length > 0)
        [settings setObject:authKey forKey:@"auth_key"];
    return [NSJSONSerialization dataWithJSONObject:settings options:0 error:NULL];
}
