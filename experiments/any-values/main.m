// Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.
#import <Foundation/Foundation.h>
#import <objc/objc-runtime.h>
#include <sys/types.h>
#include <sys/time.h>
#include <sys/resource.h>
#include <stdio.h>
#include <string.h>

extern int openstep_any_tests(void);
extern int openstep_any_wrong_cast(void);
static unsigned destroyed;
void openstep_record_deinit(void) { ++destroyed; }

@interface NSObject (AnyProbe)
- (id)bridgedReference;
@end

int main(int argc, char **argv)
{
	NSAutoreleasePool *pool;
	struct rlimit limit;
	int result = 0;
	unsigned index;
	id witness;
	Class witnessClass;
	Ivar field;
	limit.rlim_cur = limit.rlim_max = 0;
	setrlimit(RLIMIT_CORE, &limit);
	if (argc > 1 && !strcmp(argv[1], "--fail")) return openstep_any_wrong_cast();
	for (index = 0; index < 100 && !result; ++index) {
		pool = [[NSAutoreleasePool alloc] init];
		result = openstep_any_tests();
		[pool release];
		if (!result && destroyed != index + 1) result = 100 + destroyed;
	}
	pool = [[NSAutoreleasePool alloc] init];
	witnessClass = NSClassFromString(@"SWHAnyWitness");
	field = class_getInstanceVariable(witnessClass, "token");
	if (!field || field->ivar_offset != 8 || witnessClass->instance_size != 16) result = 203;
	witness = [[witnessClass alloc] init];
	if (!witness || [witness bridgedReference] != witness) result = 201;
	[witness release];
	[pool release];
	if (!result && destroyed != 101) result = 202;
	printf("%s: collection casts, nullable bridging, Any copies, Optional<Any> boxes, Objective-C return bridge and exact destruction (%d, %u)\n", result ? "FAIL" : "PASS", result, destroyed);
	return result;
}
