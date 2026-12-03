// Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

#import <AppKit/AppKit.h>
extern void openstep_startAppAutomation(void);

@interface OSAProbe : NSObject {

	NSTextField *counter;
	int count;
}
- (void)increment:(id)sender;
- (void)show;
@end

@implementation OSAProbe
- (void)increment:(id)sender {

	[counter setIntValue:++count];
}

- (void)show {

	NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(180, 180, 320, 180) styleMask:NSTitledWindowMask backing:NSBackingStoreBuffered defer:NO];
	NSView *view = [window contentView];
	NSButton *button = [[NSButton alloc] initWithFrame:NSMakeRect(20, 20, 120, 32)];
	NSTextField *text = [[NSTextField alloc] initWithFrame:NSMakeRect(20, 110, 280, 28)];
	[window setTitle:@"Automation Probe"];
	[button setTitle:@"Increment"];
	[button setTarget:self];
	[button setAction:@selector(increment:)];
	[view addSubview:button];
	[button release];
	[text setStringValue:@"Editable text"];
	[view addSubview:text];
	[text release];
	counter = [[NSTextField alloc] initWithFrame:NSMakeRect(170, 20, 100, 32)];
	[counter setEditable:NO];
	[counter setIntValue:0];
	[view addSubview:counter];
	[counter release];
	{
		NSWindow *scrollWindow = [[NSWindow alloc] initWithContentRect:NSMakeRect(180, 400, 320, 180) styleMask:NSTitledWindowMask backing:NSBackingStoreBuffered defer:NO];
		NSScrollView *scroll = [[NSScrollView alloc] initWithFrame:NSMakeRect(0, 0, 320, 180)];
		NSView *document = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 300, 500)];
		NSTextField *top = [[NSTextField alloc] initWithFrame:NSMakeRect(20, 455, 260, 28)];
		NSTextField *bottom = [[NSTextField alloc] initWithFrame:NSMakeRect(20, 15, 260, 28)];
		[scrollWindow setTitle:@"Scroll Probe"];
		[scroll setHasVerticalScroller:YES];
		[top setStringValue:@"Scroll top"];
		[bottom setStringValue:@"Scroll bottom"];
		[document addSubview:top];
		[document addSubview:bottom];
		[scroll setDocumentView:document];
		[[scrollWindow contentView] addSubview:scroll];
		[document scrollPoint:NSMakePoint(0, 500)];
		[scrollWindow makeKeyAndOrderFront:nil];
		[top release];
		[bottom release];
		[document release];
		[scroll release];
	}

	[window makeKeyAndOrderFront:nil];
}
@end

int main(void) {

	NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
	OSAProbe *probe;
	[NSApplication sharedApplication];
	openstep_startAppAutomation();
	probe = [[OSAProbe alloc] init];
	[probe show];
	[NSApp run];
	[probe release];
	[pool release];
	return 0;
}
