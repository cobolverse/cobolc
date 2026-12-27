/* The clocks are the calendar: time() is seconds since 1970 in UTC, and agrees with the host's
 * clock to within a few seconds, and the monotonic clock doesn't run backwards. */
#include <stdio.h>
#include <time.h>

int main(void)
{
    struct timespec a, b;
    clock_gettime(CLOCK_REALTIME, &a);
    clock_gettime(CLOCK_MONOTONIC, &b);
    time_t t = time(NULL);
    struct tm *g = gmtime(&t);
    printf("after 2026: %s\n", g->tm_year + 1900 >= 2026 ? "yes" : "no");
    printf("realtime and time() agree: %s\n", (a.tv_sec - t) < 3 && (t - a.tv_sec) < 3 ? "yes" : "no");
    struct timespec c; clock_gettime(CLOCK_MONOTONIC, &c);
    printf("monotonic holds: %s\n", c.tv_sec > b.tv_sec || (c.tv_sec == b.tv_sec && c.tv_nsec >= b.tv_nsec) ? "yes" : "no");
    return 42;
}
