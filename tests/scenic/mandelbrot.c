#include "tiny.h"
/* doubles: cobolc does IEEE 754 in a soft-float written in COBOL, which
 * cobol2rust turns into Rust integer arithmetic on a byte array */
int main(void) {
    const char *shade = " .:-=+*#%@";
    for (int y = -10; y <= 10; y++) {
        for (int x = -32; x <= 12; x++) {
            double cr = x / 16.0, ci = y / 8.0, zr = 0, zi = 0;
            int k = 0;
            while (k < 40 && zr * zr + zi * zi < 4.0) {
                double t = zr * zr - zi * zi + cr;
                zi = 2 * zr * zi + ci; zr = t; k++;
            }
            putchar(shade[k * 9 / 40]);
        }
        putchar('\n');
    }
    printf("pi is roughly %.6f\n", 355.0 / 113.0);
    return 0;
}
