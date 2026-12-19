/* The whole C library, as far as this trip is concerned. The stand-in
 * libc (runtime/libcobolc.cob) provides these and nothing else; a native
 * build gets the real ones. Avoid `long`: it is 32 bits on the way through
 * (wasm32) and 64 at home. */
int printf(const char *, ...);
int puts(const char *);
int putchar(int);
void *malloc(unsigned long);
void free(void *);
unsigned long strlen(const char *);
int strcmp(const char *, const char *);
void *memset(void *, int, unsigned long);
void *memcpy(void *, const void *, unsigned long);
