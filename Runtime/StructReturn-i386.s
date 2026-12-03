/* Provided 2026 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose. */
/* Darwin i386 passes a struct-result pointer on the stack; OPENSTEP i386
 * passes it in EBX. Preserve caller registers and the original message ABI.
 * These entries cover NSRect getters and convertRect:fromView:/toView:.
 */
.text
.align 2,0x90
.globl _openstep_objc_stret_8
_openstep_objc_stret_8:
	pushl %ebp
	movl %esp,%ebp
	pushl %ebx
	movl 8(%ebp),%ebx
	pushl 16(%ebp)
	pushl 12(%ebp)
	call _objc_msgSend
	addl $8,%esp
	movl %ebx,%eax
	popl %ebx
	popl %ebp
	ret $4

.align 2,0x90
.globl _openstep_objc_stret_28
_openstep_objc_stret_28:
	pushl %ebp
	movl %esp,%ebp
	pushl %ebx
	movl 8(%ebp),%ebx
	subl $28,%esp
	movl 12(%ebp),%eax
	movl %eax,0(%esp)
	movl 16(%ebp),%eax
	movl %eax,4(%esp)
	movl 20(%ebp),%eax
	movl %eax,8(%esp)
	movl 24(%ebp),%eax
	movl %eax,12(%esp)
	movl 28(%ebp),%eax
	movl %eax,16(%esp)
	movl 32(%ebp),%eax
	movl %eax,20(%esp)
	movl 36(%ebp),%eax
	movl %eax,24(%esp)
	call _objc_msgSend
	addl $28,%esp
	movl %ebx,%eax
	popl %ebx
	popl %ebp
	ret $4
