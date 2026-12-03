// Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

#import <Foundation/NSObject.h>
#import <mach/cthreads.h>
#import <objc/objc-runtime.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "ValueMetadata.h"

/* Optional's descriptor and witnesses are emitted by the Swift compiler.
 * These functions provide their target allocation/layout services, plus Any's
 * ownership operations and the original runtime's Objective-C class checks. */

OSValueWitnesses object_witnesses, any_witnesses;
static int metadata_lock, box_lock;

static void unsupported(const char *operation)
{
	fprintf(stderr, "Unsupported Swift runtime operation: %s\n", operation);
	abort();
}

static void *checked_alloc(unsigned size)
{
	void *value = calloc(1, size);
	if (!value) unsupported("allocation failed");
	return value;
}

static OSValueWitnesses *witnesses(OSMetadata *type)
{
	if (!type) unsupported("missing type metadata");
	return ((OSValueWitnesses **)type)[-1];
}

/* MARK: - Inline Objective-C reference values */

static void object_destroy(void *value, OSMetadata *type)
{
	[(id)*(void **)value release];
	*(void **)value = 0;
}
static void *reference_copy(void *dest, const void *source, OSMetadata *type)
{
	*(id *)dest = [(id)*(void *const *)source retain];
	return dest;
}
static void *object_assign_copy(void *dest, const void *source, OSMetadata *type)
{
	id value = [(id)*(void *const *)source retain];
	[(id)*(void **)dest release];
	*(id *)dest = value;
	return dest;
}
static void *object_take(void *dest, void *source, OSMetadata *type)
{
	*(void **)dest = *(void **)source;
	return dest;
}
static void *object_assign_take(void *dest, void *source, OSMetadata *type)
{
	if (dest != source) {
		[(id)*(void **)dest release];
		*(void **)dest = *(void **)source;
	}
	return dest;
}
static unsigned object_tag(const void *value, unsigned empty, OSMetadata *type)
{
	OSWord bits = *(const OSWord *)value;
	if (empty > OS_EXTRA_POINTER_VALUES) unsupported("reference enum cases");
	return bits < empty ? bits + 1 : 0;
}
static void object_store_tag(void *value, unsigned tag, unsigned empty, OSMetadata *type)
{
	if (tag > empty || empty > OS_EXTRA_POINTER_VALUES) unsupported("reference enum tag");
	if (tag) *(OSWord *)value = tag - 1;
}

OSValueWitnesses object_witnesses = {
	reference_copy, object_destroy, reference_copy, object_assign_copy,
	object_take, object_assign_take, object_tag, object_store_tag,
	4, 4, OS_VALUE_NON_POD | 3, OS_EXTRA_POINTER_VALUES
};

/* MARK: - Canonical metadata */

typedef struct OSFullExistential {
	OSValueWitnesses *value;
	OSMetadata metadata;
	unsigned flags, protocolCount;
} OSFullExistential;

extern OSFullExistential os_any_metadata, os_any_object_metadata;

typedef struct OSClassMetadata {
	OSValueWitnesses *value;
	OSMetadata metadata;
	Class objectClass;
	struct OSClassMetadata *next;
} OSClassMetadata;
static OSClassMetadata *classes;

void *swift_getObjCClassMetadata(Class objectClass)
{
	OSClassMetadata *entry;
	extern int openstep_isSwiftObjCClass(Class);
	if (!objectClass) unsupported("null Objective-C class");
	if (openstep_isSwiftObjCClass(objectClass)) return objectClass;
	spin_lock(&metadata_lock);
	for (entry = classes; entry; entry = entry->next) {
		if (entry->objectClass == objectClass) break;
	}
	if (!entry) {
		entry = checked_alloc(sizeof(*entry));
		entry->value = &object_witnesses;
		entry->metadata.kind = OS_KIND_OBJC_WRAPPER;
		entry->objectClass = objectClass;
		entry->next = classes;
		classes = entry;
	}
	spin_unlock(&metadata_lock);
	return &entry->metadata;
}

/* MARK: - Runtime-owned generic boxes */

typedef struct OSBoxMetadata {
	void (*destroy)(void *);
	OSValueWitnesses *value;
	OSMetadata metadata;
	OSWord offset;
	OSMetadata *payload;
	struct OSBoxMetadata *next;
} OSBoxMetadata;
typedef struct OSHeapBox { OSMetadata *metadata; OSWord references; } OSHeapBox;
typedef struct OSBoxPair { OSHeapBox *owner; void *value; } OSBoxPair;
static OSBoxMetadata *box_types;

static void box_destroy(void *pointer)
{
	OSHeapBox *box = pointer;
	OSBoxMetadata *type = (OSBoxMetadata *)((char *)box->metadata - 2 * sizeof(void *));
	witnesses(type->payload)->destroy((char *)box + type->offset, type->payload);
	free(box);
}

OSBoxPair swift_allocBox(OSMetadata *payload)
{
	OSBoxMetadata *type;
	OSValueWitnesses *value = witnesses(payload);
	OSWord mask = value->flags & 255;
	OSHeapBox *box;
	OSBoxPair result;
	if (mask > 7) unsupported("box alignment exceeds target allocator alignment");
	spin_lock(&metadata_lock);
	for (type = box_types; type; type = type->next) if (type->payload == payload) break;
	if (!type) {
		type = checked_alloc(sizeof(*type));
		type->destroy = box_destroy;
		type->metadata.kind = OS_KIND_HEAP_LOCAL;
		type->payload = payload;
		type->offset = (sizeof(OSHeapBox) + mask) & ~mask;
		type->next = box_types;
		box_types = type;
	}
	spin_unlock(&metadata_lock);
	box = checked_alloc(type->offset + value->size);
	box->metadata = &type->metadata;
	box->references = 1;
	result.owner = box;
	result.value = (char *)box + type->offset;
	return result;
}

void *swift_retain(void *pointer)
{
	OSHeapBox *box = pointer;
	if (!box) return 0;
	if (box->metadata->kind != OS_KIND_HEAP_LOCAL) unsupported("retain of a non-box Swift heap object");
	spin_lock(&box_lock);
	++box->references;
	spin_unlock(&box_lock);
	return box;
}

void swift_release(void *pointer)
{
	OSHeapBox *box = pointer;
	OSWord remaining;
	if (!box) return;
	if (box->metadata->kind != OS_KIND_HEAP_LOCAL) unsupported("release of a non-box Swift heap object");
	spin_lock(&box_lock);
	remaining = --box->references;
	spin_unlock(&box_lock);
	if (!remaining) ((void (**)(void *))box->metadata)[-2](box);
}

void *swift_projectBox(void *pointer)
{
	OSHeapBox *box = pointer;
	if (box->metadata->kind != OS_KIND_HEAP_LOCAL) unsupported("project of a non-box Swift heap object");
	return (char *)box + ((OSWord *)box->metadata)[1];
}

void *swift_allocObject(OSMetadata *metadata, OSWord size, OSWord alignment)
{
	OSHeapBox *box;
	if (!metadata || metadata->kind != OS_KIND_HEAP_LOCAL || size < sizeof(OSHeapBox) || alignment > 7)
		unsupported("Swift heap allocation outside supported box layout");
	box = checked_alloc(size);
	box->metadata = metadata;
	box->references = 1;
	return box;
}

void swift_deallocObject(void *pointer, OSWord size, OSWord alignment)
{
	OSHeapBox *box = pointer;
	if (!box || box->metadata->kind != OS_KIND_HEAP_LOCAL) unsupported("deallocation of a non-box Swift heap object");
	free(box);
}

/* MARK: - Any ownership */

static void *project_any(OSAny *value)
{
	if (witnesses(value->type)->flags & OS_VALUE_NON_INLINE) return swift_projectBox((void *)value->buffer[0]);
	return value->buffer;
}
static void any_destroy(void *pointer, OSMetadata *type)
{
	OSAny *value = pointer;
	if (!value->type) return;
	if (witnesses(value->type)->flags & OS_VALUE_NON_INLINE) swift_release((void *)value->buffer[0]);
	else witnesses(value->type)->destroy(value->buffer, value->type);
	memset(value, 0, sizeof(*value));
}
static void *any_copy(void *dest, const void *source, OSMetadata *type)
{
	OSAny *output = dest;
	const OSAny *input = source;
	memset(output, 0, sizeof(*output));
	output->type = input->type;
	if (!input->type) return dest;
	if (witnesses(input->type)->flags & OS_VALUE_NON_INLINE) output->buffer[0] = (OSWord)swift_retain((void *)input->buffer[0]);
	else witnesses(input->type)->initializeWithCopy(output->buffer, input->buffer, input->type);
	return dest;
}
static void *any_buffer_copy(void *dest, const void *source, OSMetadata *type)
{
	OSHeapBox *box = swift_retain(*(void *const *)source);
	*(void **)dest = box;
	return swift_projectBox(box);
}
static void *any_assign_copy(void *dest, const void *source, OSMetadata *type)
{
	OSAny temporary;
	if (dest == source) return dest;
	any_copy(&temporary, source, type);
	any_destroy(dest, type);
	memcpy(dest, &temporary, sizeof(temporary));
	return dest;
}
static void *any_take(void *dest, void *source, OSMetadata *type)
{
	memmove(dest, source, sizeof(OSAny));
	return dest;
}
static void *any_assign_take(void *dest, void *source, OSMetadata *type)
{
	if (dest != source) { any_destroy(dest, type); any_take(dest, source, type); }
	return dest;
}
static unsigned any_tag(const void *pointer, unsigned empty, OSMetadata *type)
{
	OSWord bits = (OSWord)((const OSAny *)pointer)->type;
	if (empty > OS_EXTRA_POINTER_VALUES) unsupported("existential enum cases");
	return bits < empty ? bits + 1 : 0;
}
static void any_store_tag(void *pointer, unsigned tag, unsigned empty, OSMetadata *type)
{
	if (tag > empty || empty > OS_EXTRA_POINTER_VALUES) unsupported("existential enum tag");
	if (tag) {
		memset(pointer, 0, sizeof(OSAny));
		((OSAny *)pointer)->type = (OSMetadata *)(OSWord)(tag - 1);
	}
}
OSValueWitnesses any_witnesses = {
	any_buffer_copy, any_destroy, any_copy, any_assign_copy,
	any_take, any_assign_take, any_tag, any_store_tag,
	16, 16, OS_VALUE_NON_POD | OS_VALUE_NON_INLINE | 3, OS_EXTRA_POINTER_VALUES
};

/* MARK: - Compiler-emitted Optional metadata */

extern const void *openstep_optionalDescriptor(void);
#define optional_descriptor (openstep_optionalDescriptor())
extern OSMetadataResponse openstep_optionalMetadata(OSWord, OSMetadata *);
typedef struct OSOptionalMetadata {
	OSValueWitnesses *value;
	OSMetadata metadata;
	const void *description;
	OSMetadata *payload;
} OSOptionalMetadata;
typedef struct OSGenericEntry {
	const void *descriptor;
	OSMetadata *argument;
	OSMetadata *metadata;
	struct OSGenericEntry *next;
} OSGenericEntry;
static OSGenericEntry *generic_types;

static void *relative_pointer(const void *field)
{
	int offset = *(const int *)field;
	return offset ? (char *)field + offset : 0;
}

void *swift_allocateGenericValueMetadata(const void *descriptor, OSMetadata **arguments, const void *pattern, unsigned extra)
{
	OSOptionalMetadata *result;
	OSEnumWitnesses *value;
	const OSEnumWitnesses *template;
	if (descriptor != optional_descriptor || extra != sizeof(void *)) unsupported("generic metadata allocation");
	template = relative_pointer((const char *)pattern + 12);
	if (!template) unsupported("missing enum witness pattern");
	value = checked_alloc(sizeof(*value));
	memcpy(value, template, sizeof(*value));
	result = checked_alloc(sizeof(*result));
	result->value = &value->value;
	result->metadata.kind = OS_KIND_OPTIONAL;
	result->description = descriptor;
	result->payload = arguments[0];
	return &result->metadata;
}

OSMetadataResponse swift_checkMetadataState(OSWord request, OSMetadata *metadata)
{
	OSMetadataResponse result;
	if (!metadata || (witnesses(metadata)->flags & OS_VALUE_INCOMPLETE)) unsupported("incomplete metadata dependency");
	result.metadata = metadata;
	result.state = 0;
	return result;
}

void swift_initEnumMetadataSinglePayload(OSMetadata *metadata, OSWord layoutFlags, const OSWord *layout, unsigned empty)
{
	OSValueWitnesses *value = witnesses(metadata);
	OSWord size = layout[0], alignment = layout[2] & 255;
	unsigned flags = layout[2], extra = layout[3];
	if (metadata->kind != OS_KIND_OPTIONAL || empty != 1) unsupported("single-payload enum layout");
	if (!extra) ++size;
	flags &= ~(OS_VALUE_NON_INLINE | OS_VALUE_INCOMPLETE);
	flags |= OS_VALUE_ENUM;
	if (size > 12 || alignment > 3 || (flags & OS_VALUE_NON_BITWISE_TAKABLE)) flags |= OS_VALUE_NON_INLINE;
	value->size = size;
	value->stride = (size + alignment) & ~alignment;
	if (!value->stride) value->stride = 1;
	value->flags = flags;
	value->extraInhabitantCount = extra ? extra - 1 : 255;
}

OSMetadataResponse swift_getGenericMetadata(OSWord request, OSMetadata **arguments, const void *descriptor)
{
	OSGenericEntry *entry;
	const void *pattern;
	OSMetadata *(*instantiate)(const void *, OSMetadata **, const void *);
	OSMetadataResponse (*complete)(OSMetadata *, void *, const void *);
	OSMetadataResponse result;
	if (descriptor != optional_descriptor || !arguments || !arguments[0]) unsupported("generic type not supplied");
	spin_lock(&metadata_lock);
	for (entry = generic_types; entry; entry = entry->next) if (entry->descriptor == descriptor && entry->argument == arguments[0]) break;
	if (!entry) {
		pattern = relative_pointer((const char *)descriptor + 32);
		instantiate = relative_pointer(pattern);
		complete = relative_pointer((const char *)pattern + 4);
		entry = checked_alloc(sizeof(*entry));
		entry->descriptor = descriptor;
		entry->argument = arguments[0];
		entry->metadata = instantiate(descriptor, arguments, pattern);
		result = complete(entry->metadata, 0, pattern);
		if (result.metadata || result.state) unsupported("unresolved generic metadata dependency");
		entry->next = generic_types;
		generic_types = entry;
	}
	result.metadata = entry->metadata;
	result.state = 0;
	spin_unlock(&metadata_lock);
	return result;
}

void *swift_getTypeByMangledNameInContext(const char *name, unsigned length, const void *context, const void *arguments)
{
	OSMetadata *type;
	unsigned position;
	if (context || arguments) unsupported("context-dependent type lookup");
	if (length >= 2 && !memcmp(name, "yp", 2)) { type = &os_any_metadata.metadata; position = 2; }
	else if (length >= 3 && !memcmp(name, "yXl", 3)) { type = &os_any_object_metadata.metadata; position = 3; }
	else if (length >= 4 && !memcmp(name, "So", 2)) {
		unsigned count = 0;
		char className[256];
		Class objectClass;
		position = 2;
		while (position < length && name[position] >= '0' && name[position] <= '9') {
			count = count * 10 + name[position++] - '0';
			if (count >= sizeof(className)) unsupported("Objective-C type name length");
		}
		if (!count || length - position <= count || name[position + count] != 'C') unsupported("Objective-C type name");
		memcpy(className, name + position, count);
		className[count] = 0;
		objectClass = objc_getClass(className);
		if (!objectClass) unsupported("unknown Objective-C type");
		type = swift_getObjCClassMetadata(objectClass);
		position += count + 1;
	}
	else unsupported("type lookup spelling");
	while (position < length) {
		if (length - position < 2 || memcmp(name + position, "Sg", 2)) unsupported("type lookup suffix");
		type = openstep_optionalMetadata(0, type).metadata;
		position += 2;
	}
	return type;
}

/* MARK: - Checked casts and ownership flags */

static Class object_class(OSMetadata *type)
{
	if (type->kind > 0x7ff) return (Class)type;
	if (type->kind == OS_KIND_OBJC_WRAPPER) return *(Class *)((char *)type + sizeof(OSWord));
	return Nil;
}

static unsigned cast_copy(void *dest, void *source, OSMetadata *sourceType, OSMetadata *targetType)
{
	Class targetClass;
	id object;
	OSOptionalMetadata *optional;
	OSValueWitnesses *value;
	OSBoxPair box;
	OSAny *output;
	if (sourceType == targetType) {
		witnesses(sourceType)->initializeWithCopy(dest, source, sourceType);
		return 1;
	}
	if (sourceType == &os_any_metadata.metadata) {
		OSAny *input = source;
		if (!input->type) unsupported("uninitialized Any value");
		return cast_copy(dest, project_any(input), input->type, targetType);
	}
	if (targetType == &os_any_metadata.metadata) {
		output = dest;
		memset(output, 0, sizeof(*output));
		output->type = sourceType;
		value = witnesses(sourceType);
		if (value->flags & OS_VALUE_NON_INLINE) {
			box = swift_allocBox(sourceType);
			output->buffer[0] = (OSWord)box.owner;
			value->initializeWithCopy(box.value, source, sourceType);
		}
		else value->initializeWithCopy(output->buffer, source, sourceType);
		return 1;
	}
	if (targetType->kind == OS_KIND_OPTIONAL) {
		OSMetadata *payload = *(OSMetadata **)((char *)targetType + 8);
		if (sourceType->kind == OS_KIND_OPTIONAL && ((OSEnumWitnesses *)witnesses(sourceType))->getEnumTag(source, sourceType)) {
			((OSEnumWitnesses *)witnesses(targetType))->destructiveInjectEnumTag(dest, 1, targetType);
			return 1;
		}
		if (!cast_copy(dest, source, sourceType, payload)) return 0;
		((OSEnumWitnesses *)witnesses(targetType))->destructiveInjectEnumTag(dest, 0, targetType);
		return 1;
	}
	if (sourceType->kind == OS_KIND_OPTIONAL) {
		if (((OSEnumWitnesses *)witnesses(sourceType))->getEnumTag(source, sourceType)) return 0;
		optional = (OSOptionalMetadata *)((char *)sourceType - sizeof(void *));
		return cast_copy(dest, source, optional->payload, targetType);
	}
	if (sourceType == &os_any_object_metadata.metadata || object_class(sourceType)) {
		object = *(id *)source;
		targetClass = object_class(targetType);
		if (targetType == &os_any_object_metadata.metadata || (targetClass && [object isKindOfClass:targetClass])) {
			*(id *)dest = [object retain];
			return 1;
		}
		return 0;
	}
	unsupported("cast source type not supplied");
	return 0;
}

unsigned char swift_dynamicCast(void *dest, void *source, OSMetadata *sourceType, OSMetadata *targetType, OSWord flags)
{
	unsigned success = cast_copy(dest, source, sourceType, targetType);
	if ((success && (flags & 2)) || (!success && (flags & 4))) witnesses(sourceType)->destroy(source, sourceType);
	if (!success && (flags & 1)) {
		fputs("Swift dynamic cast failed\n", stderr);
		abort();
	}
	return success != 0;
}
