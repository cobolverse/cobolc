/* __builtin_frame_address(0): where this call's frame begins. PostgreSQL measures how deep the
 * stack has grown with it (check_stack_depth), so deeper calls must give lower addresses. */
int printf(const char *, ...);

__attribute__((noinline)) static unsigned long deep(int n, unsigned long caller, unsigned long top)
{
    volatile char pad[64];                 /* a frame worth measuring */
    pad[0] = (char)n;
    unsigned long here = (unsigned long)__builtin_frame_address(0);
    if (here >= caller) return 0;          /* a deeper frame at or above its caller's: wrong */
    return n ? deep(n - 1, here, top) + (unsigned long)(pad[0] & 0) : top - here;
}

int main(void)
{
    unsigned long top = (unsigned long)__builtin_frame_address(0);
    unsigned long grown = deep(10, top, top);
    printf("ten calls deep, the stack grew %s\n", grown >= 160 ? "by at least 160 bytes" : "too little");
    return grown >= 160 ? 42 : 1;
}
