#include "tiny.h"
static const char *langs[] = { "Rust", "COBOL", "C", "LLVM", "WebAssembly", "Python" };
static void sort(const char **a, int n) {
    for (int i = 1; i < n; i++)
        for (int j = i; j > 0 && strcmp(a[j - 1], a[j]) > 0; j--) {
            const char *t = a[j]; a[j] = a[j - 1]; a[j - 1] = t;
        }
}
static void reverse(char *s) {
    int n = (int)strlen(s);
    for (int i = 0; i < n / 2; i++) { char t = s[i]; s[i] = s[n - 1 - i]; s[n - 1 - i] = t; }
}
int main(void) {
    sort(langs, 6);
    for (int i = 0; i < 6; i++) printf("%-12s|%3d|\n", langs[i], (int)strlen(langs[i]));
    char buf[32];
    memcpy(buf, "LOBOC", 6);
    reverse(buf);
    printf("reversed: %s\n", buf);
    return 0;
}
