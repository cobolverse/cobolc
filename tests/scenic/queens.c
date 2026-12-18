#include "tiny.h"
/* recursion: every call is a COBOL CALL of a RECURSIVE program with its own
 * LOCAL-STORAGE frame, which is a Rust function pushing bytes on a stack */
static int cols[8];
static int solve(int row) {
    if (row == 8) return 1;
    int found = 0;
    for (int c = 0; c < 8; c++) {
        int ok = 1;
        for (int r = 0; r < row; r++) {
            int d = cols[r] - c;
            if (d == 0 || d == row - r || d == r - row) { ok = 0; break; }
        }
        if (ok) { cols[row] = c; found += solve(row + 1); }
    }
    return found;
}
int main(void) {
    int n = solve(0);
    printf("%d ways to put 8 queens on a board without a fight\n", n);
    return n == 92 ? 0 : 1;
}
