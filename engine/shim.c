/* The calls Rust's std uses that arrived in iOS 10. */
#include <errno.h>
#include <mach/mach_time.h>
#include <sys/time.h>
#include <time.h>
int clock_gettime(int id, struct timespec *t) {
    if (id == 0) { struct timeval v; if (gettimeofday(&v, 0)) return -1; t->tv_sec = v.tv_sec; t->tv_nsec = v.tv_usec * 1000; return 0; }
    static mach_timebase_info_data_t b; if (!b.denom) mach_timebase_info(&b);
    unsigned long long n = mach_absolute_time(); n = n / b.denom * b.numer + n % b.denom * b.numer / b.denom;
    t->tv_sec = n / 1000000000ull; t->tv_nsec = n % 1000000000ull; return 0;
}
int fclonefileat(int a, int b, const char *c, int d) { errno = ENOTSUP; return -1; }
int renamex_np(const char *a, const char *b, unsigned c) { errno = ENOTSUP; return -1; }
unsigned sysdir_start_search_path_enumeration(unsigned a, unsigned b) { return 0; }
unsigned sysdir_get_next_search_path_enumeration(unsigned a, char *b) { return 0; }

/* For the self-test: wakes a kqueue three times the way mio does, and counts the times that it noticed. */
#include <sys/event.h>
#include <unistd.h>
int scale_probe_user_events(void) {
    int queue = kqueue(), noticed = 0;
    struct kevent event, add = {0, EVFILT_USER, EV_ADD | EV_CLEAR, 0, 0, 0};
    struct kevent wake = {0, EVFILT_USER, EV_ADD | EV_ONESHOT, NOTE_TRIGGER, 0, 0};
    struct timespec limit = {0, 200000000};
    kevent(queue, &add, 1, 0, 0, 0);
    for (int i = 0; i < 3; i++) {
        kevent(queue, &wake, 1, 0, 0, 0);
        noticed += kevent(queue, 0, 0, &event, 1, &limit) == 1;
    }
    close(queue);
    return noticed;
}
