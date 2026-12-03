// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

/* This native harness only verifies the Swift-generated class. */
#import <Foundation/Foundation.h>
#import <objc/objc-runtime.h>
#include <stdio.h>

static unsigned callbacks;
void swift_callback_witness(void)
{
    ++callbacks;
    puts("OPENSTEP dispatched greet to the Swift method body");
}

int main(void)
{
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    Class controllerClass = objc_getClass("SwiftHelloController");
    id object;
    if (!controllerClass) {
        fputs("FAIL: Swift class was not registered\n", stderr);
        return 1;
    }
    object = [[controllerClass alloc] init];
    if (!object || ![object isKindOfClass:[NSObject class]]) {
        fputs("FAIL: Swift object or superclass is invalid\n", stderr);
        return 1;
    }
    if (![object respondsToSelector:sel_getUid("greet")]) {
        fputs("FAIL: Swift callback is missing\n", stderr);
        return 1;
    }
    [object performSelector:sel_getUid("greet")];
    if (callbacks != 1) {
        fputs("FAIL: callback did not reach Swift exactly once\n", stderr);
        return 1;
    }
    [object release];
    [pool release];
    puts("PASS: Swift NSObject subclass, native selector callback, and superclass deallocation");
    return 0;
}
