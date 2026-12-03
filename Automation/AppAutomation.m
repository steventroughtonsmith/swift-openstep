// Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

/* Optional test instrumentation. It uses only this application's windows and
 * event queue, and is inactive unless OPENSTEP_APP_AUTOMATION names a private
 * existing directory. Call openstep_startAppAutomation before entering run(). */
#import <AppKit/AppKit.h>
#include <sys/types.h>
#include <sys/stat.h>
#include <sys/param.h>
#include <sys/vfs.h>
#include <stdlib.h>
#include <unistd.h>
extern int statfs(const char *, struct statfs *);

#define AUTOMATION_INTERVAL 0.25
#define MAX_REQUEST_BYTES 16384
#define MAX_CAPTURE_DIMENSION 2048
#define MIN_CAPTURE_FREE_BYTES (16 * 1024 * 1024)

@interface OSAAppAutomation : NSObject {

	NSString *directory;
	BOOL processing;
}
- (id)initWithDirectory:(NSString *)path;
- (void)poll:(NSTimer *)timer;
@end

@implementation OSAAppAutomation

- (id)initWithDirectory:(NSString *)path {

	self = [super init];
	if (self) directory = [path copy];
	return self;
}

- (void)dealloc {

	[directory release];
	[super dealloc];
}

- (NSString *)path:(NSString *)name {

	return [directory stringByAppendingPathComponent:name];
}

- (NSWindow *)window:(NSDictionary *)request {

	return [NSApp windowWithWindowNumber:[[request objectForKey:@"window"] intValue]];
}

- (NSArray *)windows {

	NSMutableArray *result = [NSMutableArray array];
	NSArray *windows = [NSApp windows];
	unsigned i;
	for (i = 0; i < [windows count]; ++i) {
		NSWindow *window = [windows objectAtIndex:i];
		NSSize size = [[window contentView] bounds].size;
		if (![window isVisible] || size.width < 32 || size.height < 32) continue;
		[result addObject:[NSDictionary dictionaryWithObjectsAndKeys:[NSNumber numberWithInt:[window windowNumber]], @"number", [window title], @"title", [NSNumber numberWithFloat:size.width], @"width", [NSNumber numberWithFloat:size.height], @"height", nil]];
	}
	return result;
}

- (void)describeView:(NSView *)view in:(NSMutableArray *)result depth:(unsigned)depth {

	NSMutableDictionary *entry;
	NSArray *children;
	unsigned i;
	if (depth > 32 || [result count] >= 1024) return;
	entry = [NSMutableDictionary dictionary];
	[entry setObject:NSStringFromClass([view class]) forKey:@"class"];
	[entry setObject:NSStringFromRect([view convertRect:[view bounds] toView:nil]) forKey:@"frame"];
	if ([view respondsToSelector:@selector(title)]) [entry setObject:[(id)view title] forKey:@"text"];
	else if ([view respondsToSelector:@selector(stringValue)]) [entry setObject:[(id)view stringValue] forKey:@"text"];
	if ([view isKindOfClass:[NSButton class]]) [entry setObject:[NSNumber numberWithInt:[(NSButton *)view state]] forKey:@"state"];
	[result addObject:entry];
	children = [view subviews];
	for (i = 0; i < [children count]; ++i) [self describeView:[children objectAtIndex:i] in:result depth:depth + 1];
}

- (BOOL)capture:(NSWindow *)window {

	NSView *view = [window contentView];
	NSRect bounds = [view bounds];
	NSBitmapImageRep *bitmap = nil;
	NSData *data;
	BOOL focused = NO, success = NO;
	struct statfs space;
	if (bounds.size.width <= 0 || bounds.size.height <= 0 || bounds.size.width > MAX_CAPTURE_DIMENSION || bounds.size.height > MAX_CAPTURE_DIMENSION) return NO;
	if (statfs([directory cString], &space) || space.f_bavail < 0 || (double)space.f_bavail * space.f_bsize < MIN_CAPTURE_FREE_BYTES) return NO;
	NS_DURING
		[view display];
		[view lockFocus];
		focused = YES;
		bitmap = [[NSBitmapImageRep alloc] initWithFocusedViewRect:bounds];
		[view unlockFocus];
		focused = NO;
		data = [bitmap TIFFRepresentationUsingCompression:NSTIFFCompressionLZW factor:1.0];
		success = [data writeToFile:[self path:@"capture.tiff"] atomically:YES];
	NS_HANDLER
		if (focused) [view unlockFocus];
		success = NO;
	NS_ENDHANDLER
	[bitmap release];
	return success;
}

- (NSDictionary *)describeMenu:(NSMenu *)menu depth:(unsigned)depth {

	NSMutableArray *items = [NSMutableArray array];
	NSArray *array = [menu itemArray];
	unsigned index;
	if (depth > 8 || [array count] > 128) [NSException raise:@"InvalidMenu" format:@"Menu exceeds inspection bounds"];
	[menu update];
	for (index = 0; index < [array count]; ++index) {
		id item = [array objectAtIndex:index];
		NSMutableDictionary *entry = [NSMutableDictionary dictionary];
		[entry setObject:[item title] forKey:@"title"];
		[entry setObject:[NSNumber numberWithInt:[item isEnabled]] forKey:@"enabled"];
		[entry setObject:[item keyEquivalent] forKey:@"key"];
		[entry setObject:[NSNumber numberWithUnsignedInt:[item keyEquivalentModifierMask]] forKey:@"modifiers"];
		if ([item hasSubmenu] && [[item target] isKindOfClass:[NSMenu class]]) [entry setObject:[self describeMenu:[item target] depth:depth + 1] forKey:@"submenu"];
		[items addObject:entry];
	}
	return [NSDictionary dictionaryWithObjectsAndKeys:[menu title], @"title", items, @"items", nil];
}

- (void)invokeMenu:(NSDictionary *)request {

	NSString *path = [request objectForKey:@"path"];
	NSArray *parts;
	NSMenu *menu = [NSApp mainMenu];
	unsigned index;
	if (![path isKindOfClass:[NSString class]] || ![path length] || [path length] > 512) [NSException raise:@"InvalidMenu" format:@"Expected a bounded menu path"];
	parts = [path componentsSeparatedByString:@"/"];
	if ([parts count] > 8) [NSException raise:@"InvalidMenu" format:@"Menu path is too deep"];
	for (index = 0; index < [parts count]; ++index) {
		id item;
		[menu update];
		item = [menu itemWithTitle:[parts objectAtIndex:index]];
		if (!item || ![item isEnabled]) [NSException raise:@"InvalidMenu" format:@"Menu item is missing or disabled"];
		if (index + 1 == [parts count]) {
			if ([item hasSubmenu] || ![item action]) [NSException raise:@"InvalidMenu" format:@"Expected a menu command"];
			[NSApp activateIgnoringOtherApps:YES];
			if (![NSApp sendAction:[item action] to:[item target] from:item]) [NSException raise:@"InvalidMenu" format:@"Menu command had no receiver"];
			return;
		}
		if (![item hasSubmenu] || ![[item target] isKindOfClass:[NSMenu class]]) [NSException raise:@"InvalidMenu" format:@"Expected a submenu"];
		menu = [item target];
	}
}

- (void)resize:(NSDictionary *)request window:(NSWindow *)window {

	float width = [[request objectForKey:@"width"] floatValue];
	float height = [[request objectForKey:@"height"] floatValue];
	NSSize minimum = [window minSize];
	if (width != width || height != height || width < minimum.width || height < minimum.height || width > MAX_CAPTURE_DIMENSION || height > MAX_CAPTURE_DIMENSION) [NSException raise:@"InvalidInput" format:@"Window size is outside its supported capture bounds"];
	[window setContentSize:NSMakeSize(width, height)];
}

- (void)click:(NSDictionary *)request window:(NSWindow *)window {

	NSView *view = [window contentView];
	NSRect bounds = [view bounds];
	NSPoint point = NSMakePoint([[request objectForKey:@"x"] floatValue], [[request objectForKey:@"y"] floatValue]);
	NSEvent *down, *up;
	unsigned click, count = [request objectForKey:@"count"] ? [[request objectForKey:@"count"] intValue] : 1;
	if (count < 1 || count > 2) [NSException raise:@"InvalidInput" format:@"Click count must be one or two"];
	if (!NSPointInRect(point, bounds)) [NSException raise:@"InvalidInput" format:@"Point must be inside the application's window"];
	if (![view isFlipped]) point.y = bounds.size.height - point.y;
	point = [view convertPoint:point toView:nil];
	[NSApp activateIgnoringOtherApps:YES];
	[window makeKeyWindow];
	for (click = 1; click <= count; ++click) {
		down = [NSEvent mouseEventWithType:NSLeftMouseDown location:point modifierFlags:0 timestamp:[NSDate timeIntervalSinceReferenceDate] windowNumber:[window windowNumber] context:[NSApp context] eventNumber:click * 2 - 1 clickCount:click pressure:1];
		up = [NSEvent mouseEventWithType:NSLeftMouseUp location:point modifierFlags:0 timestamp:[NSDate timeIntervalSinceReferenceDate] windowNumber:[window windowNumber] context:[NSApp context] eventNumber:click * 2 clickCount:click pressure:0];
		[NSApp postEvent:down atStart:NO];
		[NSApp postEvent:up atStart:NO];
	}
}

- (void)drag:(NSDictionary *)request window:(NSWindow *)window {

	NSView *view = [window contentView];
	NSRect bounds = [view bounds];
	NSPoint start = NSMakePoint([[request objectForKey:@"x"] floatValue], [[request objectForKey:@"y"] floatValue]);
	NSPoint end = NSMakePoint([[request objectForKey:@"to_x"] floatValue], [[request objectForKey:@"to_y"] floatValue]);
	unsigned index, steps = 8;
	if (!NSPointInRect(start, bounds) || !NSPointInRect(end, bounds)) [NSException raise:@"InvalidInput" format:@"Drag must stay inside the application's window"];
	if (![view isFlipped]) { start.y = bounds.size.height - start.y; end.y = bounds.size.height - end.y; }
	start = [view convertPoint:start toView:nil];
	end = [view convertPoint:end toView:nil];
	[NSApp activateIgnoringOtherApps:YES];
	[window makeKeyWindow];
	for (index = 0; index <= steps + 1; ++index) {
		unsigned position = index > steps ? steps : index;
		NSPoint point = NSMakePoint(start.x + (end.x - start.x) * position / steps, start.y + (end.y - start.y) * position / steps);
		NSEventType type = index == 0 ? NSLeftMouseDown : index == steps + 1 ? NSLeftMouseUp : NSLeftMouseDragged;
		NSEvent *event = [NSEvent mouseEventWithType:type location:point modifierFlags:0 timestamp:[NSDate timeIntervalSinceReferenceDate] windowNumber:[window windowNumber] context:[NSApp context] eventNumber:index + 1 clickCount:1 pressure:index == steps + 1 ? 0 : 1];
		[NSApp postEvent:event atStart:NO];
	}
}

- (void)scroll:(NSDictionary *)request window:(NSWindow *)window {

	NSView *view = [window contentView];
	NSRect bounds = [view bounds], documentBounds, visible;
	NSPoint point = NSMakePoint([[request objectForKey:@"x"] floatValue], [[request objectForKey:@"y"] floatValue]);
	NSView *hit, *document;
	NSScrollView *scroll;
	float fraction = [[request objectForKey:@"fraction"] floatValue], extent;
	if (!NSPointInRect(point, bounds) || fraction != fraction || fraction < 0 || fraction > 1) [NSException raise:@"InvalidInput" format:@"Expected an in-window point and scroll fraction from zero to one"];
	if (![view isFlipped]) point.y = bounds.size.height - point.y;
	hit = [view hitTest:[view convertPoint:point toView:[view superview]]];
	while (hit && ![hit isKindOfClass:[NSScrollView class]]) hit = [hit superview];
	if (!hit) [NSException raise:@"InvalidInput" format:@"Point is not inside a scroll view"];
	scroll = (NSScrollView *)hit;
	document = [scroll documentView];
	if (!document) [NSException raise:@"InvalidInput" format:@"Scroll view has no document"];
	documentBounds = [document bounds];
	visible = [[scroll contentView] bounds];
	extent = documentBounds.size.height - visible.size.height;
	if (extent < 0) extent = 0;
	point = NSMakePoint(documentBounds.origin.x, documentBounds.origin.y + ([document isFlipped] ? fraction : 1 - fraction) * extent);
	[document scrollPoint:point];
	[scroll reflectScrolledClipView:[scroll contentView]];
}

- (void)type:(NSDictionary *)request window:(NSWindow *)window {

	NSString *text = [request objectForKey:@"text"];
	unsigned flags = [[request objectForKey:@"modifiers"] intValue];
	unsigned index;
	NSEvent *down, *up;
	if (![text isKindOfClass:[NSString class]] || [text length] > 256) [NSException raise:@"InvalidInput" format:@"Expected at most 256 characters"];
	[NSApp activateIgnoringOtherApps:YES];
	[window makeKeyWindow];
	for (index = 0; index < [text length]; ++index) {
		NSString *character = [text substringWithRange:NSMakeRange(index, 1)];
		down = [NSEvent keyEventWithType:NSKeyDown location:NSMakePoint(0, 0) modifierFlags:flags timestamp:[NSDate timeIntervalSinceReferenceDate] windowNumber:[window windowNumber] context:[NSApp context] characters:character charactersIgnoringModifiers:character isARepeat:NO keyCode:0];
		up = [NSEvent keyEventWithType:NSKeyUp location:NSMakePoint(0, 0) modifierFlags:flags timestamp:[NSDate timeIntervalSinceReferenceDate] windowNumber:[window windowNumber] context:[NSApp context] characters:character charactersIgnoringModifiers:character isARepeat:NO keyCode:0];
		[NSApp postEvent:down atStart:NO];
		[NSApp postEvent:up atStart:NO];
	}
}

- (void)poll:(NSTimer *)timer {

	NSString *path = [self path:@"request.plist"];
	NSDictionary *request;
	NSMutableDictionary *reply;
	struct stat info;
	if (processing || lstat([path cString], &info)) return;
	if ((info.st_mode & S_IFMT) != S_IFREG || info.st_uid != getuid() || info.st_size > MAX_REQUEST_BYTES) return;
	processing = YES;
	reply = [NSMutableDictionary dictionary];
	NS_DURING
		NSString *action;
		NSWindow *window;
		request = [NSDictionary dictionaryWithContentsOfFile:path];
		unlink([path cString]);
		if (!request) [NSException raise:@"InvalidRequest" format:@"Expected an OPENSTEP dictionary"];
		[reply setObject:[request objectForKey:@"id"] forKey:@"id"];
		action = [request objectForKey:@"action"];
		if ([action isEqualToString:@"windows"]) [reply setObject:[self windows] forKey:@"windows"];
		else if ([action isEqualToString:@"menus"]) [reply setObject:[self describeMenu:[NSApp mainMenu] depth:0] forKey:@"menu"];
		else if ([action isEqualToString:@"menu"]) [self invokeMenu:request];
		else {
			window = [self window:request];
			if (!window) [NSException raise:@"InvalidWindow" format:@"No application window with that number"];
			if ([action isEqualToString:@"capture"]) {
				if (![self capture:window]) [NSException raise:@"CaptureFailed" format:@"Capture failed or insufficient disk space"];
			}
			else if ([action isEqualToString:@"resize"]) [self resize:request window:window];
			else if ([action isEqualToString:@"click"]) [self click:request window:window];
			else if ([action isEqualToString:@"drag"]) [self drag:request window:window];
			else if ([action isEqualToString:@"scroll"]) [self scroll:request window:window];
			else if ([action isEqualToString:@"type"]) [self type:request window:window];
			else if ([action isEqualToString:@"views"]) {
				NSMutableArray *views = [NSMutableArray array];
				[self describeView:[window contentView] in:views depth:0];
				[reply setObject:views forKey:@"views"];
			}
			else [NSException raise:@"InvalidAction" format:@"Unknown automation action"];
		}
		[reply setObject:@"ok" forKey:@"status"];
	NS_HANDLER
		unlink([path cString]);
		[reply setObject:@"error" forKey:@"status"];
		[reply setObject:[localException reason] forKey:@"message"];
	NS_ENDHANDLER
	[reply writeToFile:[self path:@"response.plist"] atomically:YES];
	processing = NO;
}
@end

void openstep_startAppAutomation(void) {

	const char *name = getenv("OPENSTEP_APP_AUTOMATION");
	struct stat info;
	OSAAppAutomation *agent;
	NSTimer *timer;
	NSString *directory;
	if (!name || name[0] != '/' || lstat(name, &info) || (info.st_mode & S_IFMT) != S_IFDIR || info.st_uid != getuid() || (info.st_mode & 077)) return;
	directory = [NSString stringWithCString:name];
	[NSApplication sharedApplication];
	agent = [[OSAAppAutomation alloc] initWithDirectory:directory];
	timer = [NSTimer timerWithTimeInterval:AUTOMATION_INTERVAL target:agent selector:@selector(poll:) userInfo:nil repeats:YES];
	[[NSRunLoop currentRunLoop] addTimer:timer forMode:NSDefaultRunLoopMode];
	[[NSRunLoop currentRunLoop] addTimer:timer forMode:NSModalPanelRunLoopMode];
	[agent release];
	[[NSDictionary dictionaryWithObjectsAndKeys:[NSNumber numberWithInt:getpid()], @"pid", nil] writeToFile:[directory stringByAppendingPathComponent:@"ready.plist"] atomically:YES];
}
