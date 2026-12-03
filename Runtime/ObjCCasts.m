// Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

#import <Foundation/NSObject.h>
#include <stdio.h>
#include <stdlib.h>

id swift_dynamicCastObjCClass(id object, Class target)
{
	if (object && target && [object isKindOfClass:target]) return object;
	return nil;
}

id swift_dynamicCastObjCClassUnconditional(id object, Class target, const char *filename, unsigned line, unsigned column)
{
	id result = swift_dynamicCastObjCClass(object, target);
	if (!result) {
		fputs("Swift Objective-C cast failed\n", stderr);
		abort();
	}
	return result;
}

/* The backend's supported Swift classes are genuine ObjC1 subclasses whose
 * metadata address points are their native Class objects. */
id swift_dynamicCastClass(id object, Class target)
{
	return swift_dynamicCastObjCClass(object, target);
}

id swift_dynamicCastClassUnconditional(id object, Class target, const char *filename, unsigned line, unsigned column)
{
	return swift_dynamicCastObjCClassUnconditional(object, target, filename, line, column);
}
