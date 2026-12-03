/* Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose. */
#include <string.h>

/* LLVM's Darwin memset lowering uses this newer spelling. */
void __bzero(void *destination, unsigned long count)
{
	memset(destination, 0, count);
}
