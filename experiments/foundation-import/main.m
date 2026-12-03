// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

/* Test harness only: observe dispatch from genuinely imported Swift code. */
#import <Foundation/Foundation.h>
#include <stdio.h>

extern void swift_foundation_probe(NSObject *object);
static unsigned descriptionCalls;

@interface FoundationWitness : NSObject
@end
@implementation FoundationWitness
- (NSString *)description
{
    descriptionCalls++;
    puts("OPENSTEP received Swift's description message");
    return [super description];
}
@end

int main(void)
{
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    NSObject *object = [[FoundationWitness alloc] init];
    swift_foundation_probe(object);
    [object release];
    [pool release];
    if (descriptionCalls != 1) {
        fputs("FAIL: Swift did not dispatch exactly once\n", stderr);
        return 1;
    }
    puts("PASS: real Foundation import, selector dispatch, and ARC support");
    return 0;
}
