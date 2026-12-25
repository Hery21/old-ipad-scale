#import "SCLog.h"

static const NSUInteger LongestLog = 400;

static NSMutableArray<NSString *> *Lines(void) {
    static NSMutableArray *lines;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        lines = [NSMutableArray array];
    });
    return lines;
}

void SCLog(NSString *format, ...) {
    va_list arguments;
    va_start(arguments, format);
    NSString *text = [[NSString alloc] initWithFormat:format arguments:arguments];
    va_end(arguments);
    NSLog(@"SC %@", text);
    NSString *time = [NSDateFormatter localizedStringFromDate:[NSDate date]
                                                    dateStyle:NSDateFormatterNoStyle
                                                    timeStyle:NSDateFormatterMediumStyle];
    NSMutableArray *lines = Lines();
    @synchronized(lines) {
        [lines addObject:[NSString stringWithFormat:@"%@  %@", time, text]];
        if (lines.count > LongestLog)
            [lines removeObjectAtIndex:0];
    }
}

NSString *SCLogText(void) {
    NSMutableArray *lines = Lines();
    @synchronized(lines) {
        return [lines componentsJoinedByString:@"\n"];
    }
}
