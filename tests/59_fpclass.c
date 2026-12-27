/* llvm.is.fpclass: clang turns isinf, isnan, isfinite and fpclassify-style tests into one
 * intrinsic with a bit mask of IEEE classes (PostgreSQL's float8in and float4in use them). */
int printf(const char *, ...);

__attribute__((noinline)) static double mk(unsigned long long bits) { union { unsigned long long u; double d; } x = { bits }; return x.d; }
__attribute__((noinline)) static float mkf(unsigned bits) { union { unsigned u; float f; } x = { bits }; return x.f; }
__attribute__((noinline)) static int classes(double d)
{
    return (__builtin_isinf(d) ? 1 : 0) | (__builtin_isnan(d) ? 2 : 0) | (__builtin_isfinite(d) ? 4 : 0)
         | (__builtin_isnormal(d) ? 8 : 0) | (d == 0.0 ? 16 : 0) | (__builtin_isinf_sign(d) < 0 ? 32 : 0);
}
__attribute__((noinline)) static int fclasses(float f)
{
    return (__builtin_isinf(f) ? 1 : 0) | (__builtin_isnan(f) ? 2 : 0) | (__builtin_isfinite(f) ? 4 : 0)
         | (__builtin_isnormal(f) ? 8 : 0);
}

int main(void)
{
    unsigned long long d[] = { 0x7FF0000000000000ull, 0xFFF0000000000000ull, 0x7FF8000000000000ull,
                               0x7FF0000000000001ull, 0x0000000000000001ull, 0x8000000000000000ull,
                               0x3FF0000000000000ull, 0xC000000000000000ull };
    unsigned f[] = { 0x7F800000u, 0xFF800000u, 0x7FC00000u, 0x00000001u, 0x3F800000u, 0x80000000u };
    unsigned sum = 0;
    for (int i = 0; i < 8; i++) { int c = classes(mk(d[i])); printf("%d ", c); sum = sum * 3 + c; }
    for (int i = 0; i < 6; i++) { int c = fclasses(mkf(f[i])); printf("%d ", c); sum = sum * 3 + c; }
    printf("\n");
    /* the native build (gcc/clang -m32) prints the same line */
    return sum == 0 ? 1 : 42;
}
