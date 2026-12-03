// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

/* ARC entry points used by Swift, implemented with OPENSTEP's real messages.
 * OPENSTEP predates ARC's runtime entry points and return-value handshake.
 * Ordinary retain/autorelease operations preserve the required ownership.
 */
#import <Foundation/NSObject.h>

id objc_retain(id object)
{
    return [object retain];
}

void objc_release(id object)
{
    [object release];
}

id objc_autorelease(id object)
{
    return [object autorelease];
}

id objc_retainAutoreleasedReturnValue(id object)
{
    return [object retain];
}

id objc_autoreleaseReturnValue(id object)
{
    return [object autorelease];
}

id objc_allocWithZone(Class objectClass)
{
    return [(id)objectClass allocWithZone:(NSZone *)0];
}

/* The supported Swift classes use native ObjC1 class objects as metatypes. */
void *swift_getObjectType(id object)
{
#ifdef OPENSTEP_ANY_RUNTIME
    extern void *swift_getObjCClassMetadata(Class);
    return swift_getObjCClassMetadata(object->isa);
#else
    return object->isa;
#endif
}

Class swift_getInitializedObjCClass(Class objectClass)
{
    return [(id)objectClass class];
}

/* This target's supported heap objects all use the original ObjC1 runtime.
 * Swift-native heap allocation is not supplied by this bootstrap runtime.
 */
id swift_unknownObjectRetain(id object)
{
    return [object retain];
}

void swift_unknownObjectRelease(id object)
{
    [object release];
}

/* ObjC1 predates .cxx_destruct dispatch from NSObject deallocation. The backend
 * calls this after Swift deinit and before the original superclass frees self.
 * Looking up the compiler-generated destructor also handles WMO outlining.
 */
#import <objc/objc-runtime.h>
void openstep_objc_destroyFields(id object, Class objectClass)
{
	SEL selector = sel_getUid(".cxx_destruct");
	Method method = class_getInstanceMethod(objectClass, selector);
	if (method) {
		((void (*)(id, SEL))method->method_imp)(object, selector);
	}
}
