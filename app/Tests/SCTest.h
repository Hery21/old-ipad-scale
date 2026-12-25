#import <Foundation/Foundation.h>

extern int SCTestFailures;

#define SCAssertEqual(actual, expected)                                                            \
    do {                                                                                           \
        id a = (actual), e = (expected);                                                           \
        if (a != e && ![a isEqual:e]) {                                                            \
            SCTestFailures++;                                                                      \
            fprintf(stderr, "%s:%d: got <%s>, expected <%s>\n", __FILE__, __LINE__,                \
                    [[a description] UTF8String], [[e description] UTF8String]);                   \
        }                                                                                          \
    } while (0)
#define SCAssert(condition) SCAssertEqual((condition) ? @"yes" : @"no: " #condition, @"yes")
