// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

#import <Foundation/Foundation.h>
#include <stdio.h>
/* The checked i386 Swift ABI returns this optional reference in eax. */
extern NSObject *swift_foundation_construct(void);
int main(void)
{
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    NSObject *object = swift_foundation_construct();
    if (!object || ![object isKindOfClass:[NSObject class]]) {
        fputs("FAIL: Swift did not return an NSObject\n", stderr);
        return 1;
    }
    if ([object retainCount] != 1) {
        fputs("FAIL: returned object must have one owned reference\n", stderr);
        return 1;
    }
    [object release];
    [pool release];
    puts("PASS: Swift constructed and used a real NSObject; ownership is +1");
    return 0;
}
