// Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

#import <Foundation/Foundation.h>
#include <sys/types.h>
#include <sys/time.h>
#include <sys/resource.h>
#include <stdio.h>
#include <string.h>

extern int openstep_cast_tests(void);
extern int openstep_force_wrong_cast(void);

int main(int argc, char **argv)
{
	NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
	int result;
	struct rlimit limit;
	limit.rlim_cur = limit.rlim_max = 0;
	setrlimit(RLIMIT_CORE, &limit);
	if (argc > 1 && !strcmp(argv[1], "--fail")) {
		result = openstep_force_wrong_cast();
		puts("FAIL: an invalid unconditional cast returned");
		return 1;
	}
	result = openstep_cast_tests();
	if (result) printf("FAIL: Objective-C cast test %d\n", result);
	else puts("PASS: checked Objective-C casts preserve identity, reject mismatches and accept native superclasses");
	[pool release];
	return result;
}
