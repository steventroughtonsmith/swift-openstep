/* Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose. */
#ifndef OPENSTEP_VALUE_METADATA_H
#define OPENSTEP_VALUE_METADATA_H

/* Swift's i386 value metadata address point has its witness pointer at -4. */
typedef unsigned long OSWord;
typedef struct OSMetadata { OSWord kind; } OSMetadata;
typedef struct OSMetadataResponse { OSMetadata *metadata; OSWord state; } OSMetadataResponse;
typedef struct OSValueWitnesses {
	void *(*initializeBufferWithCopyOfBuffer)(void *, const void *, OSMetadata *);
	void (*destroy)(void *, OSMetadata *);
	void *(*initializeWithCopy)(void *, const void *, OSMetadata *);
	void *(*assignWithCopy)(void *, const void *, OSMetadata *);
	void *(*initializeWithTake)(void *, void *, OSMetadata *);
	void *(*assignWithTake)(void *, void *, OSMetadata *);
	unsigned (*getEnumTagSinglePayload)(const void *, unsigned, OSMetadata *);
	void (*storeEnumTagSinglePayload)(void *, unsigned, unsigned, OSMetadata *);
	OSWord size, stride;
	unsigned flags, extraInhabitantCount;
} OSValueWitnesses;

typedef struct OSEnumWitnesses {
	OSValueWitnesses value;
	unsigned (*getEnumTag)(const void *, OSMetadata *);
	void (*destructiveProjectEnumData)(void *, OSMetadata *);
	void (*destructiveInjectEnumTag)(void *, unsigned, OSMetadata *);
} OSEnumWitnesses;

typedef struct OSAny { OSWord buffer[3]; OSMetadata *type; } OSAny;
typedef char OSRequireI386Pointers[sizeof(void *) == 4 ? 1 : -1];

#define OS_KIND_OPTIONAL 0x202
#define OS_KIND_EXISTENTIAL 0x303
#define OS_KIND_OBJC_WRAPPER 0x305
#define OS_KIND_HEAP_LOCAL 0x400
#define OS_VALUE_NON_POD 0x10000
#define OS_VALUE_NON_INLINE 0x20000
#define OS_VALUE_NON_BITWISE_TAKABLE 0x100000
#define OS_VALUE_ENUM 0x200000
#define OS_VALUE_INCOMPLETE 0x400000
#define OS_EXTRA_POINTER_VALUES 4096

#endif
