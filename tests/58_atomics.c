/* atomicrmw, cmpxchg and fences: what PostgreSQL's spinlocks and pg_atomic_* are made of.
 * One thread, so c2cob lowers them to plain loads and stores (opt -passes=loweratomic). */
#include <stdint.h>
int printf(const char *, ...);

__attribute__((noinline)) static int spin(volatile int *lock)
{
    /* test-and-set, as s_lock.h does it */
    return __sync_lock_test_and_set(lock, 1);
}

__attribute__((noinline)) static int one(void) { return 1; }

int main(void)
{
    static volatile int lock;
    static uint32_t u32 = 7;
    static uint64_t u64 = 0xFFFFFFFFull;
    int t = one();   /* 1 at run time: clang can't fold what follows */

    int first = spin(&lock), second = spin(&lock);
    __sync_lock_release(&lock);
    uint32_t old = __atomic_fetch_add(&u32, 5 * t, __ATOMIC_SEQ_CST);         /* 7 -> 12 */
    uint32_t o2 = __atomic_fetch_sub(&u32, 2 * t, __ATOMIC_SEQ_CST);          /* 12 -> 10 */
    __atomic_fetch_or(&u32, 0x100u * t, __ATOMIC_SEQ_CST);                    /* 0x10A */
    __atomic_fetch_and(&u32, 0x0FFu, __ATOMIC_SEQ_CST);                       /* 0x00A */
    __atomic_fetch_xor(&u32, 0x3u * t, __ATOMIC_SEQ_CST);                     /* 0x009 */
    uint64_t o64 = __atomic_exchange_n(&u64, (uint64_t)t << 40, __ATOMIC_SEQ_CST);
    uint32_t expect = 9;
    int ok1 = __atomic_compare_exchange_n(&u32, &expect, 30u + t, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);
    expect = 99;
    int ok2 = __atomic_compare_exchange_n(&u32, &expect, 77u, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);
    __atomic_thread_fence(__ATOMIC_SEQ_CST);
    printf("tas %d %d, old %u %u, u32 %u, expect %u, cas %d %d, o64 %llu, u64 %llu\n",
           first, second, old, o2, u32, expect, ok1, ok2,
           (unsigned long long)o64, (unsigned long long)u64);
    if (first == 0 && second == 1 && lock == 0 && old == 7 && o2 == 12 && u32 == 31 && expect == 31
        && ok1 && !ok2 && o64 == 0xFFFFFFFFull && u64 == (1ull << 40))
        return 42;
    return 1;
}
