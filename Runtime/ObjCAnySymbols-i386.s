# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.
# Full metadata includes the value-witness prefix before the address point.
.data
.align 2
.globl _os_any_metadata
.globl _$sypN
_os_any_metadata:
_$sypN:
.long _any_witnesses
.long 0x303
.long 0x80000000
.long 0
.globl _os_any_object_metadata
.globl _$syXlN
_os_any_object_metadata:
_$syXlN:
.long _object_witnesses
.long 0x303
.long 0
.long 0
.text
.align 2
.globl _openstep_optionalDescriptor
_openstep_optionalDescriptor:
movl $_$sSqMn, %eax
ret
.globl _openstep_optionalMetadata
_openstep_optionalMetadata:
jmp _$sSqMa
