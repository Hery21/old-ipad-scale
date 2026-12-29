#import "SCGuide.h"
#import "SCInput.h"
#import "SCMood.h"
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
    NSData *json = SCEngineSettings(@"/a \"b\"", @"https://c", @"d", @" key\n", 8055, nil);
    NSDictionary *expected = @{
        @"key_file" : @"/a \"b\"",
        @"control_url" : @"https://c",
        @"hostname" : @"d",
        @"auth_key" : @"key",
        @"proxy_port" : [NSNumber numberWithInteger:8055],
        @"bridges" : @[]
    };
    SCAssertEqual([NSJSONSerialization JSONObjectWithData:json options:0 error:NULL], expected);
    json = SCEngineSettings(@"a", @"b", @"c", @" ", 1, nil);
    SCAssertEqual([[NSJSONSerialization JSONObjectWithData:json options:0
                                                     error:NULL] objectForKey:@"auth_key"],
                  nil);
}

static void TestBridges(void) {
    NSDictionary *none = @{};
    SCAssert(SCFreeBridgePort(none) == 3390);
    NSDictionary *two = [NSDictionary
        dictionaryWithObjectsAndKeys:[NSNumber numberWithInteger:3390], @"a.test",
                                     [NSNumber numberWithInteger:3392], @"b.test", nil];
    SCAssert(SCFreeBridgePort(two) ==
             3391); // the others keep theirs: they are saved in the remote desktop app
    NSData *json = SCEngineSettings(@"a", @"b", @"c", nil, 1, two);
    NSArray *bridges = [[NSJSONSerialization JSONObjectWithData:json options:0
                                                          error:NULL] objectForKey:@"bridges"];
    SCAssert(bridges.count == 2);
    NSDictionary *first = @{
        @"host" : @"a.test",
        @"port" : [NSNumber numberWithInteger:3390],
        @"to" : [NSNumber numberWithInteger:3389]
    };
    SCAssert([bridges containsObject:first]);
}

static void TestSeen(void) {
    NSArray *peers = Status(@"{\"peers\":[{\"last_seen\":1000},{\"last_seen\":null},{}]}").peers;
    SCAssertEqual([[peers objectAtIndex:0] lastSeen], [NSDate dateWithTimeIntervalSince1970:1000]);
    SCAssertEqual([[peers objectAtIndex:1] lastSeen], nil);
    SCAssertEqual([[peers objectAtIndex:2] lastSeen], nil);

    NSDate *now = [NSDate dateWithTimeIntervalSince1970:100000000];
    double minute = 60, hour = 3600, day = 86400;
    double ago[] = {-500, 30,      minute,   59 * minute, hour,    23 * hour,
                    day,  2 * day, 13 * day, 14 * day,    40 * day};
    NSArray *expected = @[
        @"seen just now", @"seen just now", @"seen 1 minute ago", @"seen 59 minutes ago",
        @"seen 1 hour ago", @"seen 23 hours ago", @"seen yesterday", @"seen 2 days ago",
        @"seen 13 days ago", @"seen 2 weeks ago", @"seen 5 weeks ago"
    ];
    for (NSUInteger i = 0; i < expected.count; i++)
        SCAssertEqual(SCSeenText([now dateByAddingTimeInterval:-ago[i]], now),
                      [expected objectAtIndex:i]);
    SCAssertEqual(SCSeenText(nil, now), @"offline");
}

static void CheckMood(SCMood *mood, SCPose pose, NSString *title, NSString *detail, SCDeed deed) {
    SCAssert(mood.pose == pose);
    SCAssertEqual(mood.title, title);
    SCAssertEqual(mood.detail, detail);
    SCAssert(mood.deed == deed);
    SCAssert((mood.deed == SCDeedNone) == (mood.deedTitle.length == 0));
}

static void TestMood(void) {
    SCStatus *running =
        Status(@"{\"state\":\"running\",\"name\":\"ipad3\",\"address\":\"100.64.0.2\"}");
    CheckMood(SCMoodFor(running, SCTestPassed), SCPoseUp, @"The tunnel holds.",
              @"ipad3, 100.64.0.2", SCDeedDisconnect);
    SCStatus *status = Status(@"{\"state\":\"connecting\"}");
    CheckMood(SCMoodFor(status, SCTestPassed), SCPoseDigging, @"Digging.",
              @"Connecting, which can take a minute", SCDeedDisconnect);
    status = Status(@"{\"state\":\"connecting\",\"message\":\"no answer\"}");
    CheckMood(SCMoodFor(status, SCTestPassed), SCPoseDigging, @"Digging.",
              @"Trying again: no answer", SCDeedDisconnect);
    status = Status(@"{\"state\":\"needs_login\"}");
    CheckMood(SCMoodFor(status, SCTestPassed), SCPoseWaiting, @"At the entrance.",
              @"Waiting for your approval", SCDeedDisconnect);
    status = Status(@"{\"state\":\"failed\",\"message\":\"refused\"}");
    CheckMood(SCMoodFor(status, SCTestPassed), SCPoseRock, @"Hit a rock.", @"refused",
              SCDeedConnect);
    status = Status(@"{}");
    CheckMood(SCMoodFor(status, SCTestPassed), SCPoseWaiting, @"Taking a nap.", @"Not connected",
              SCDeedConnect);
    CheckMood(SCMoodFor(status, SCTestRunning), SCPoseDigging, @"Testing its paws.",
              @"Checking that this iPad encrypts correctly", SCDeedNone);
    CheckMood(SCMoodFor(status, SCTestFailed), SCPoseRock, @"Hit a rock.",
              @"The self-test failed, so it will not connect", SCDeedTest);
}

/// The guide quotes the mole; it must say what the mole really says.
static void TestGuide(void) {
    NSString *text = SCGuideMarkdown();
    NSArray *states = @[ @"stopped", @"connecting", @"needs_login", @"running", @"failed" ];
    for (NSString *state in states) {
        NSString *json = [NSString stringWithFormat:@"{\"state\":\"%@\"}", state];
        SCMood *mood = SCMoodFor(Status(json), SCTestPassed);
        BOOL quoted = [text rangeOfString:mood.title].location != NSNotFound;
        SCAssertEqual(quoted ? mood.title : nil, mood.title);
    }
    SCAssert(SCGuideTopics().count > 0);
    for (SCTopic *topic in SCGuideTopics()) {
        SCAssert(topic.title.length > 0 && topic.items.count > 0);
        for (SCGuideItem *item in topic.items) {
            SCAssert(item.title.length > 0 && item.text.length > 0);
            SCAssertEqual(item.title.length <= 34 ? nil : item.title, nil); // one line in portrait
            SCAssert(item.pose >= SCGuideNoPose && item.pose <= SCPoseRock);
        }
    }
    SCTopic *safari = SCGuideTopicForSafari();
    SCAssert([SCGuideTopics() containsObject:safari]);
}

int main(int argc, char **argv) {
    if (argc > 1) { // for docs/guide.md
        @autoreleasepool {
            fputs([SCGuideMarkdown() UTF8String], stdout);
        }
        return 0;
    }
    @autoreleasepool {
        TestStatus();
        TestServer();
        TestHostname();
        TestPage();
        TestTailnetHosts();
        TestSettings();
        TestSeen();
        TestBridges();
        TestMood();
        TestGuide();
    }
    if (SCTestFailures == 0)
        puts("Core tests: all passed");
    return SCTestFailures > 0;
}
