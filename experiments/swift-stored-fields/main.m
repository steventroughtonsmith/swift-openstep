// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

#import <AppKit/AppKit.h>
#import <objc/objc-runtime.h>
#include <stdio.h>
#include <string.h>

@interface NSObject (LOSProbeMethods)
- (void)step;
- (void)increment;
- (int)probeCount;
- (int)moveCount;
- (void)setWitness:(NSObject *)object;
@end

static int destructions;
@interface LOSWitness : NSObject
@end
@implementation LOSWitness
- (void)dealloc
{
	++destructions;
	[super dealloc];
}
@end

int main(void)
{
	NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
	Class cls = objc_getClass("LOSStoredProbe");
	id a, b, witness;
	int i;
	const char *names[] = {"board", "moves", "ticking", "time", "witness"};
	int offsets[] = {4, 8, 12, 16, 24};
	if (!cls || cls->instance_size != 28 || !cls->ivars || cls->ivars->ivar_count != 5) {
		puts("FAIL: stored Swift class layout"); return 1;
	}
	for (i = 0; i < 5; ++i) {
		if (strcmp(cls->ivars->ivar_list[i].ivar_name, names[i]) || cls->ivars->ivar_list[i].ivar_offset != offsets[i]) {
			puts("FAIL: native ivar names or offsets"); return 1;
		}
	}
	a = [[cls alloc] init];
	b = [[cls alloc] init];
	if ([a moveCount] || [b moveCount]) { puts("FAIL: Swift field initialization"); return 1; }
	[a step]; [a step]; [b step];
	if ([a moveCount] != 2 || [b moveCount] != 1) { puts("FAIL: independent Swift instance state"); return 1; }
	witness = [[LOSWitness alloc] init];
	[a setWitness:witness];
	if ([witness retainCount] != 2) { puts("FAIL: Swift strong ivar ownership"); return 1; }
	[witness release];
	[a release]; [b release];
	if (destructions != 1) { puts("FAIL: Swift stored-reference destruction"); return 1; }
	{
		Class viewClass = objc_getClass("LOSViewProbe");
		NSView *view;
		NSRect frame;
		if (!viewClass || viewClass->super_class != objc_getClass("NSView") || viewClass->instance_size != 96 || viewClass->ivars->ivar_list[0].ivar_offset != 84 || viewClass->ivars->ivar_list[1].ivar_offset != 88) {
			puts("FAIL: inherited native NSView layout"); return 1;
		}
		view = [[viewClass alloc] initWithFrame:NSMakeRect(11, 17, 80, 90)];
		frame = [view frame];
		if ([view probeCount] != 7 || frame.origin.x != 11 || frame.origin.y != 17 || frame.size.width != 80 || frame.size.height != 90) {
			puts("FAIL: inherited NSView initializer or Swift stored-field initialization"); return 1;
		}
		[view increment];
		if ([view probeCount] != 8) { puts("FAIL: inherited NSView field access"); return 1; }
		[view release];
		puts("PASS: native NSView superclass layout, inherited frame initialization and aligned Swift fields");
	}
	[pool release];
	puts("PASS: native Swift ivar layout, initialization, independent instances, strong ownership and destruction");
	return 0;
}
