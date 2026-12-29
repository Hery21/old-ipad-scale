#import "SCMood.h"

enum { SCGuideNoPose = -1 };

/// One step or answer.
@interface SCGuideItem : NSObject {
    NSString *_title, *_text;
    NSInteger _pose;
}
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *text;
/// An SCPose to show beside it, or SCGuideNoPose.
@property (nonatomic) NSInteger pose;
@end

@interface SCTopic : NSObject {
    NSString *_title;
    NSArray *_items;
}
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSArray *items; // SCGuideItem
@end

/// How to use the app. The same objects each time.
NSArray *SCGuideTopics(void);
/// The one that needs a button to copy the proxy's address.
SCTopic *SCGuideTopicForSafari(void);
/// All of it for docs/guide.md, which check.sh keeps up to date.
NSString *SCGuideMarkdown(void);
