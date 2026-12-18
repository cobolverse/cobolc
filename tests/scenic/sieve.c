#include "tiny.h"
/* primes below 5000, with malloc'd memory that is really a COBOL
 * PIC X(4194304) that is really a Rust Vec<u8> */
int main(void) {
    int n = 5000, count = 0, last = 0;
    char *composite = malloc(n);
    memset(composite, 0, n);
    for (int i = 2; i < n; i++) {
        if (composite[i]) continue;
        count++; last = i;
        if (count <= 10) printf("%d ", i);
        for (int j = i * i; j < n; j += i) composite[j] = 1;
    }
    printf("...\n%d primes below %d, the last is %d\n", count, n, last);
    free(composite);
    return count % 256;
}
