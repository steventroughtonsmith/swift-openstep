// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

/* Native startup only. All application UI and actions are authored in Swift. */
#import <Foundation/NSAutoreleasePool.h>
extern void swift_appkit_main(void);
int main(int argc, const char **argv)
{
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    swift_appkit_main();
    [pool release];
    return 0;
}
