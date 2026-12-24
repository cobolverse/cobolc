/* The common cases of double arithmetic, which runtime/softfloat.cob takes
   a short cut for: close exponents (so that additions cancel, round and
   tie), significands with few bits, neighbours, results next to the
   subnormal and overflow limits, zeros, integers and truncation. 18 has
   everything else. The expected output is the same program compiled
   natively (x86-64 SSE, -ffp-contract=off). */
int printf(const char *, ...);

typedef unsigned long long u64;
typedef union { double d; u64 u; } D;
static u64 state = 0x2545F4914F6CDD1Dull;
static u64 next(void) { state ^= state << 13; state ^= state >> 7; state ^= state << 17; return state; }

static double gen(D near) {
    D x; u64 m = next(), e = 1003 + next() % 41;
    switch (next() % 6) {
    case 0: m &= ~0ull << (next() % 52); break;
    case 1: m |= (1ull << (next() % 52)) - 1; break;
    case 2: m = near.u + next() % 5; e = (near.u >> 52) & 2047; break;
    case 3: e = 1023 + next() % 3; break;
    default: break;
    }
    switch (next() % 32) {
    case 0: e = 1; break;
    case 1: e = 2046; break;
    case 2: e = 0; m = 0; break;
    case 3: x.d = (double)(int)(next() % 201) - 100.0; return x.d;
    }
    x.u = (next() & 1) << 63 | e << 52 | (m & 0x000FFFFFFFFFFFFFull);
    return x.d;
}

static u64 h;
static void mix(u64 v) { h = (h ^ v) * 0x100000001B3ull; }
static void mixd(double d) { D x; x.d = d; if (d != d) x.u = 0x7FF8000000000000ull; mix(x.u); }

int main(void) {
    static const char *const name[] = { "add", "sub", "mul", "div", "cmp", "int" };
    D a, b;
    a.d = 1.0;
    for (int op = 0; op < 6; op++) {
        h = 0xCBF29CE484222325ull;
        for (int i = 0; i < 4000; i++) {
            b.d = gen(a);
            a.d = gen(b);
            switch (op) {
            case 0: mixd(a.d + b.d); break;
            case 1: mixd(a.d - b.d); break;
            case 2: mixd(a.d * b.d); break;
            case 3: mixd(a.d / b.d); break;
            case 4: mix((a.d < b.d) | (a.d <= b.d) << 1 | (a.d == b.d) << 2 | (a.d != b.d) << 3
                        | (a.d >= b.d) << 4 | (a.d > b.d) << 5); break;
            default: {
                long long n = (long long)next() >> (next() % 64);
                mixd((double)n);
                mixd((double)(int)n);
                if (a.d > -2147483649.0 && a.d < 2147483648.0) mix((u64)(long long)(int)a.d);
                if (a.d > -9e18 && a.d < 9e18) mix((u64)(long long)a.d);
            } }
        }
        printf("%s %016llx\n", name[op], h);
    }
    return 42;
}
