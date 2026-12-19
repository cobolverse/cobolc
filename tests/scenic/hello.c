#include "tiny.h"
int main(void) {
    puts("Hello from C.");
    printf("This line was C, then LLVM IR, then COBOL, then Rust, then %s.\n", "machine code");
    printf("It took the scenic route: %d languages, %d compilers, 0 regrets.\n", 4, 4);
    return 0;
}
