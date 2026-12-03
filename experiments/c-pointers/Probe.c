/* Provided 2026 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose. */
#include <stdio.h>
#include "Probe.h"

int pointer_increment(int *value)
{
	*value += 5;
	return *value;
}

int pointer_publish(int *value, int **result)
{
	*result = value;
	return *value;
}

extern int openstep_pointer_tests(void);
int main(void)
{
	int result = openstep_pointer_tests();
	if (result) {
		printf("FAIL: scoped C pointer test %d\n", result);
		return 1;
	}
	puts("PASS: scoped pointer storage, native C mutation, optional pointer output and shared pointee access");
	return 0;
}
