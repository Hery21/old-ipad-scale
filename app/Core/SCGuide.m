#import "SCGuide.h"

@implementation SCGuideItem
@synthesize title = _title, text = _text, pose = _pose;
@end

@implementation SCTopic
@synthesize title = _title, items = _items;
@end

static SCGuideItem *Posed(NSInteger pose, NSString *title, NSString *text) {
    SCGuideItem *item = [[SCGuideItem alloc] init];
    item.pose = pose;
    item.title = title;
    item.text = text;
    return item;
}

static SCGuideItem *Item(NSString *title, NSString *text) {
    return Posed(SCGuideNoPose, title, text);
}

static SCTopic *Topic(NSString *title, NSArray *items) {
    SCTopic *topic = [[SCTopic alloc] init];
    topic.title = title;
    topic.items = items;
    return topic;
}

static NSArray *MakeTopics(void) {
    return @[
        Topic(@"Connect this iPad",
              @[
                  Item(@"1. Tap Connect",
                       @"Tap it once and wait. The first time can take a minute on this iPad."),
                  Item(@"2. Scan the code", @"A QR code appears. Scan it with your phone's camera "
                                            @"and sign in to Tailscale there, with "
                                            @"the account your other devices use."),
                  Item(@"3. Approve the iPad",
                       @"Confirm on your phone. The code on the iPad goes away by itself."),
                  Item(@"4. Done", @"Your devices appear as rooms. From now on Mole connects by "
                                   @"itself when you open it. Tailscale "
                                   @"asks you to approve again after about six months, unless you "
                                   @"turn off key expiry for this iPad on "
                                   @"its admin page."),
              ]),
        Topic(
            @"Control a computer",
            @[
                Item(@"1. Allow it on the computer",
                     @"Windows: Settings, System, Remote Desktop. Windows Home does not have it. "
                     @"Ubuntu: Settings, System, Remote Desktop. Tailscale has to run on it too."),
                Item(@"2. Turn it on in Mole",
                     @"Tap the computer's room, then Remote desktop. Mole gives it an address on "
                     @"this iPad, such as 127.0.0.1:3390, and copies it."),
                Item(@"3. Add it once",
                     @"In Microsoft Remote Desktop, add a desktop and paste that address as its "
                     @"name. It stays the same, so you do this only once for each computer."),
                Item(@"4. Every time after that",
                     @"Open Mole and wait for: The tunnel holds. Then open Microsoft Remote "
                     @"Desktop and tap the computer. Mole goes on in the background."),
                Item(@"At home", @"On the same Wi-Fi you can also use the computer's own address, "
                                 @"without Mole."),
            ]),
        Topic(
            @"Open a web page",
            @[
                Item(@"Tap a room, then Web page",
                     @"For devices that serve one, such as a NAS, a router or a home server."),
                Item(@"Add a port", @"Many pages live on a port. Tap Dig to an address and type "
                                    @"the name and the port, such as nas:5000."),
                Item(@"Caved-in tunnels",
                     @"That device is off or not connected. The room says when it was last seen."),
            ]),
        Topic(@"What the mole tells you",
              @[
                  Posed(SCPoseUp, @"The tunnel holds.",
                        @"Connected. The line below has the name and address of this iPad."),
                  Posed(SCPoseDigging, @"Digging.",
                        @"Connecting, or trying again after the network was gone."),
                  Posed(SCPoseWaiting, @"At the entrance.",
                        @"Waiting for you to approve this iPad with your phone."),
                  Posed(SCPoseWaiting, @"Taking a nap.",
                        @"Not connected, because you have not asked for it."),
                  Posed(SCPoseRock, @"Hit a rock.",
                        @"It did not work, and trying again alone will not help. The line below "
                        @"says why."),
              ]),
        Topic(@"Use Safari",
              @[
                  Item(@"1. Copy the address", @"Tap the button at the end of this page."),
                  Item(@"2. Tell iOS", @"In Settings, open Wi-Fi and tap the (i) of your network. "
                                       @"Under HTTP Proxy choose Auto, and "
                                       @"paste the address as the URL."),
                  Item(@"3. Keep Mole awake",
                       @"In Mole's Setup, turn on Run in the background. It costs battery."),
                  Item(@"4. Open a device", @"Type its name in Safari, such as http://nas. Other "
                                            @"websites stay as they were."),
                  Item(@"To undo it", @"Set HTTP Proxy back to Off. The setting belongs to that "
                                      @"one Wi-Fi network, and it does not work "
                                      @"on mobile data."),
              ]),
        Topic(@"Use your own Headscale",
              @[
                  Item(@"1. Set the server", @"In Setup, tap Server and type its address. It must "
                                             @"use https with a trusted certificate."),
                  Item(@"2. Connect", @"Scan the code as usual. Headscale then shows a command to "
                                      @"run on the server. An auth key works "
                                      @"too: tap Connect with an auth key."),
              ]),
        Topic(@"When it does not work",
              @[
                  Item(@"It keeps digging", @"Check that Safari can open a website. Then tap Stop, "
                                            @"wait a moment, and tap Connect."),
                  Item(@"No code appears", @"Tap Show the sign-in code. If that is not there, Mole "
                                           @"has not reached the server yet."),
                  Item(@"A page does not open", @"Try it with the port, such as nas:5000. Check "
                                                @"that the device serves a web page at all: "
                                                @"open it from another device."),
                  Item(@"Remote desktop fails",
                       @"Mole must say that the tunnel holds, and the computer must be awake. Use "
                       @"the address with the port, such as 127.0.0.1:3390."),
                  Item(@"Mole closes at once", @"The jailbreak is off after every restart of the "
                                               @"iPad. Run Carbon, then open Mole."),
                  Item(@"Something else", @"Tap Log and read the last lines. Do not post them in "
                                          @"public: they can contain sign-in links and "
                                          @"addresses."),
              ]),
        Topic(@"What Mole cannot do",
              @[
                  Item(@"Other apps", @"Mole is not a VPN for the whole iPad. Only Mole's browser, "
                                      @"Safari and remote desktop can reach your devices."),
                  Item(@"Reaching this iPad", @"Your other devices see it in their list, but there "
                                              @"is nothing on it to open."),
                  Item(@"Exit nodes and subnets",
                       @"Mole reaches the devices themselves, not the networks behind them."),
              ]),
    ];
}

NSArray *SCGuideTopics(void) {
    static NSArray *topics;
    if (!topics)
        topics = [MakeTopics() copy];
    return topics;
}

SCTopic *SCGuideTopicForSafari(void) {
    for (SCTopic *topic in SCGuideTopics())
        if ([topic.title isEqualToString:@"Use Safari"])
            return topic;
    return nil;
}

NSString *SCGuideMarkdown(void) {
    NSMutableString *text = [NSMutableString
        stringWithString:@"# How to use Mole\n\nThe same guide is in the app: tap Guide.\n"];
    for (SCTopic *topic in SCGuideTopics()) {
        [text appendFormat:@"\n## %@\n\n", topic.title];
        for (SCGuideItem *item in topic.items)
            [text appendFormat:@"**%@**  \n%@\n\n", item.title, item.text];
        [text deleteCharactersInRange:NSMakeRange(text.length - 1, 1)];
    }
    return text;
}
