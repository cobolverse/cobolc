#include "tiny.h"
static int steps(unsigned int n) {
    int s = 0;
    while (n != 1) { n = (n & 1) ? 3 * n + 1 : n / 2; s++; }
    return s;
}
int main(void) {
    int best = 0, arg = 1;
    for (unsigned int i = 1; i < 3000; i++) {
        int s = steps(i);
        if (s > best) { best = s; arg = i; }
    }
    printf("longest Collatz chain below 3000 starts at %d: %d steps\n", arg, best);
    return 0;
}
