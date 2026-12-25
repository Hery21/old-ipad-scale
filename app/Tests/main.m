#import "SCInput.h"
#import "SCStatus.h"
#import "SCTest.h"

int SCTestFailures;

static SCStatus *Status(NSString *json) {
    return SCStatusFromJSON([json dataUsingEncoding:NSUTF8StringEncoding]);
}

static void TestStatus(void) {
    SCStatus *status = Status(
        @"{\"state\":\"running\",\"message\":\"\",\"login_url\":\"\",\"address\":\"100.64.0.2\","
        @"\"name\":\"ipad3\",\"peers\":[{\"name\":\"nas\",\"full_name\":\"nas.tail.test\","
        @"\"address\":\"100.64.0.1\",\"online\":true}, 5]}");
    SCAssert(status.state == SCStateRunning);
    SCAssertEqual(status.address, @"100.64.0.2");
    SCAssertEqual(status.name, @"ipad3");
    SCAssert(status.peers.count == 1);
    SCPeer *peer = [status.peers objectAtIndex:0];
    SCAssertEqual(peer.name, @"nas");
    SCAssertEqual(peer.fullName, @"nas.tail.test");
    SCAssertEqual(peer.address, @"100.64.0.1");
    SCAssert(peer.online);

    status = Status(
        @"{\"state\":\"needs_login\",\"login_url\":\"https://login.test/a\",\"peers\":null}");
    SCAssert(status.state == SCStateNeedsLogin);
    SCAssertEqual(status.loginURL, @"https://login.test/a");
    SCAssertEqual(status.peers, @[]);

    NSArray *unreadable =
        @[ @"", @"nonsense", @"[]", @"{}", @"{\"state\":7}", @"{\"state\":\"new\"}" ];
    for (NSString *json in unreadable) {
        SCAssert(Status(json).state == SCStateStopped);
        SCAssertEqual(Status(json).message, @"");
    }
    SCAssert(SCStatusFromJSON(nil).state == SCStateStopped);
}

static void TestServer(void) {
    SCAssertEqual(SCServerFromText(nil), SCTailscaleServer);
    SCAssertEqual(SCServerFromText(@"  "), SCTailscaleServer);
    SCAssertEqual(SCServerFromText(@"head.example.com "), @"https://head.example.com");
    SCAssertEqual(SCServerFromText(@"https://head.example.com:8443//"),
                  @"https://head.example.com:8443");
    SCAssertEqual(SCServerFromText(@"http://head.example.com"), nil);
    SCAssertEqual(SCServerFromText(@"https://"), nil);
    SCAssertEqual(SCServerFromText(@"two words"), nil);
}

static void TestHostname(void) {
    SCAssertEqual(SCHostnameFromText(@"Hery's iPad 3!"), @"hery-s-ipad-3");
    SCAssertEqual(SCHostnameFromText(@"--a__b--"), @"a-b");
    SCAssertEqual(SCHostnameFromText(@""), @"ipad3");
    SCAssertEqual(SCHostnameFromText(nil), @"ipad3");
    NSString *longName = [@"" stringByPaddingToLength:80 withString:@"a" startingAtIndex:0];
    SCAssert(SCHostnameFromText(longName).length == 63);
}

static void TestPage(void) {
    SCAssertEqual(SCPageFromText(@"nas:8080").absoluteString, @"http://nas:8080");
    SCAssertEqual(SCPageFromText(@" https://nas/a?b ").absoluteString, @"https://nas/a?b");
    SCAssertEqual(SCPageFromText(@"100.64.0.1").host, @"100.64.0.1");
    SCAssertEqual(SCPageFromText(@"what is this"), nil);
    SCAssertEqual(SCPageFromText(@"file:///etc/passwd"), nil);
    SCAssertEqual(SCPageFromText(@"javascript://nas/"), nil);
    SCAssertEqual(SCPageFromText(@""), nil);
}

static void TestTailnetHosts(void) {
    NSArray *peers =
        Status(@"{\"peers\":[{\"name\":\"nas\",\"full_name\":\"nas.tail.test\"},{\"name\":\"\"}]}")
            .peers;
    NSArray *inside =
        @[ @"nas", @"NAS", @"nas.tail.test", @"nas.tail.test.", @"100.64.0.1", @"100.127.255.255" ];
    for (NSString *host in inside)
        SCAssertEqual(SCIsTailnetHost(host, peers) ? host : nil, host);
    NSArray *outside = @[
        @"", @".", @"example.com", @"nas.example.com", @"100.63.0.1", @"100.128.0.1", @"100.64.0",
        @"100.64.0.256", @"100.64.0.x"
    ];
    for (NSString *host in outside)
        SCAssertEqual(SCIsTailnetHost(host, peers) ? host : nil, nil);
    SCAssert(!SCIsTailnetHost(nil, peers));
}

static void TestSettings(void) {
    NSData *json = SCEngineSettings(@"/a \"b\"", @"https://c", @"d", @" key\n", 8055);
    NSDictionary *expected = @{
        @"key_file" : @"/a \"b\"",
        @"control_url" : @"https://c",
        @"hostname" : @"d",
        @"auth_key" : @"key",
        @"proxy_port" : [NSNumber numberWithInteger:8055]
    };
    SCAssertEqual([NSJSONSerialization JSONObjectWithData:json options:0 error:NULL], expected);
    json = SCEngineSettings(@"a", @"b", @"c", @" ", 1);
    SCAssertEqual([[NSJSONSerialization JSONObjectWithData:json options:0
                                                     error:NULL] objectForKey:@"auth_key"],
                  nil);
}

int main(void) {
    @autoreleasepool {
        TestStatus();
        TestServer();
        TestHostname();
        TestPage();
        TestTailnetHosts();
        TestSettings();
    }
    if (SCTestFailures == 0)
        puts("Core tests: all passed");
    return SCTestFailures > 0;
}
