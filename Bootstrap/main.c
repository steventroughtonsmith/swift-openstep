// Provided 2026-12-02 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

/* OPENSTEP's cc supplies its own crt0 and C library. */
extern void swift_hello(void);

int main(void)
{
    swift_hello();
    return 0;
}
