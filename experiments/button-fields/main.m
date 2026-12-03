// Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.
#import <AppKit/AppKit.h>
#import <objc/objc-runtime.h>
#include <stdio.h>

@interface NSObject (ButtonProbeMethods)
- (int)probeValue;
- (void)setWitness:(NSObject *)object;
@end

extern int openstep_button_downcast(NSButton *object);
static int destructions;
@interface SWHButtonWitness : NSObject
@end
@implementation SWHButtonWitness
- (void)dealloc { ++destructions; [super dealloc]; }
@end

int main(void)
{
	NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
	Class cls = objc_getClass("SWHButtonProbe");
	Ivar counter = class_getInstanceVariable(cls, "counter");
	Ivar witnessField = class_getInstanceVariable(cls, "witness");
	NSButton *button, *other;
	NSObject *witness;
	int result = 0;
	[NSApplication sharedApplication];
	if (!cls || cls->instance_size != 100 || !counter || counter->ivar_offset != 92 || !witnessField || witnessField->ivar_offset != 96) result = 1;
	button = [[cls alloc] initWithFrame:NSMakeRect(4, 8, 120, 32)];
	[button setTitle:@"Native Button"];
	if ([button probeValue] != 17 || ![[button title] isEqualToString:@"Native Button"] || ![button cell]) result = 2;
	other = [[NSButton alloc] initWithFrame:NSMakeRect(0, 0, 20, 20)];
	if (openstep_button_downcast(button) != 17 || openstep_button_downcast(other) != -1) result = 6;
	[other release];
	[button setTarget:button];
	[button setAction:sel_getUid("hit:")];
	[button performClick:nil];
	if ([button probeValue] != 18) result = 3;
	witness = [[SWHButtonWitness alloc] init];
	[button setWitness:witness];
	if ([witness retainCount] != 2) result = 4;
	[witness release];
	[button release];
	if (destructions != 1) result = 5;
	printf("%s: native NSButton layout, cell/title, inherited initializer and action, Swift fields and strong destruction (%d)\n", result ? "FAIL" : "PASS", result);
	[pool release];
	return result;
}
