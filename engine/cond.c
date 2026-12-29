/* Condition variables made of dispatch semaphores, instead of iOS's own.
 *
 * On the iPad 3 (iOS 9.3.6) threads that sleep in Rust's Condvar were not woken: Mole 0.3.1 hung there on 29 Dec 2026.
 * Semaphores work. Linked into the app, these replace the system's functions for our own code only.
 * scale_probe_system_cond measures the originals, to find out what is wrong with them.
 * PC_TEST: `gcc -DPC_TEST -pthread cond.c` makes a stress test for Linux. */
#include <errno.h>
#include <pthread.h>
#include <stdbool.h>
#include <stdint.h>
#include <time.h>

#ifdef PC_TEST
#include <semaphore.h>
typedef struct { void *room[6]; } cond_t;
#define NAME(x) test_##x
typedef sem_t semaphore;
static void sem_make(semaphore *s) { sem_init(s, 0, 0); }
static void sem_wake(semaphore *s) { sem_post(s); }
static void sem_free(semaphore *s) { sem_destroy(s); }
static void sem_sleep(semaphore *s, const struct timespec *t) {
    if (!t) { while (sem_wait(s)) {} return; }
    struct timespec end;
    clock_gettime(CLOCK_REALTIME, &end);
    end.tv_nsec += t->tv_nsec, end.tv_sec += t->tv_sec + end.tv_nsec / 1000000000, end.tv_nsec %= 1000000000;
    while (sem_timedwait(s, &end) && errno == EINTR) {}
}
#else
#include <dispatch/dispatch.h>
typedef pthread_cond_t cond_t;
#define NAME(x) x
typedef dispatch_semaphore_t semaphore;
static void sem_make(semaphore *s) { *s = dispatch_semaphore_create(0); }
static void sem_wake(semaphore *s) { dispatch_semaphore_signal(*s); }
static void sem_free(semaphore *s) { dispatch_release(*s); }
static void sem_sleep(semaphore *s, const struct timespec *t) {
    bool forever = !t || t->tv_sec > 1000000000; /* 30 years */
    dispatch_semaphore_wait(*s, forever ? DISPATCH_TIME_FOREVER
                                        : dispatch_time(DISPATCH_TIME_NOW, t->tv_sec * 1000000000ll + t->tv_nsec));
}
#endif

struct sleeper { semaphore bell; struct sleeper *next; bool woken; };
/* Lies in the space after the signature word, which PTHREAD_COND_INITIALIZER fills with zeros. */
struct queue { long signature; struct sleeper *first; };
_Static_assert(sizeof(struct queue) <= sizeof(cond_t), "no room");

/* For all queues: held for a few instructions only. A sleeper leaves with it, so nobody rings a bell that is gone. */
static pthread_mutex_t queues = PTHREAD_MUTEX_INITIALIZER;

static int sleep_in(cond_t *cond, pthread_mutex_t *mutex, const struct timespec *limit) {
    struct queue *queue = (struct queue *)cond;
    struct sleeper me = {.next = 0, .woken = false}, **end;
    sem_make(&me.bell);
    pthread_mutex_lock(&queues);
    for (end = &queue->first; *end; end = &(*end)->next) {}
    *end = &me;
    pthread_mutex_unlock(&queues);
    pthread_mutex_unlock(mutex);

    sem_sleep(&me.bell, limit);

    pthread_mutex_lock(&queues);
    if (!me.woken) {
        for (end = &queue->first; *end != &me; end = &(*end)->next) {}
        *end = me.next;
    }
    pthread_mutex_unlock(&queues);
    sem_free(&me.bell);
    pthread_mutex_lock(mutex);
    return me.woken ? 0 : ETIMEDOUT;
}

static int wake(cond_t *cond, bool all) {
    struct queue *queue = (struct queue *)cond;
    pthread_mutex_lock(&queues);
    do {
        struct sleeper *s = queue->first;
        if (!s) break;
        queue->first = s->next;
        s->woken = true;
        sem_wake(&s->bell);
    } while (all);
    pthread_mutex_unlock(&queues);
    return 0;
}

int NAME(pthread_cond_wait)(cond_t *restrict c, pthread_mutex_t *restrict m) { return sleep_in(c, m, 0); }
int NAME(pthread_cond_timedwait_relative_np)(cond_t *c, pthread_mutex_t *m, const struct timespec *t) { return sleep_in(c, m, t); }
int NAME(pthread_cond_signal)(cond_t *c) { return wake(c, false); }
int NAME(pthread_cond_broadcast)(cond_t *c) { return wake(c, true); }
int NAME(pthread_cond_destroy)(cond_t *c) { return 0; }

#ifndef PC_TEST
#include <dlfcn.h>
#include <mach/mach_time.h>
#include <unistd.h>

typedef int (*timed_wait)(pthread_cond_t *, pthread_mutex_t *, const struct timespec *);
static struct {
    pthread_mutex_t mutex;
    pthread_cond_t cond;
    timed_wait wait;
    bool timed;
    volatile bool ready, done;
    volatile int result;
} probe = {.mutex = PTHREAD_MUTEX_INITIALIZER, .cond = PTHREAD_COND_INITIALIZER};

static void *probe_sleeper(void *unused) {
    struct timespec limit = {2, 0};
    pthread_mutex_lock(&probe.mutex);
    probe.ready = true;
    probe.result = probe.timed ? probe.wait(&probe.cond, &probe.mutex, &limit)
                               : ((int (*)(pthread_cond_t *, pthread_mutex_t *))probe.wait)(&probe.cond, &probe.mutex);
    probe.done = true;
    pthread_mutex_unlock(&probe.mutex);
    return 0;
}

/* Puts a thread to sleep with iOS's own function and wakes it. 0: it woke at once. 1000: it still sleeps after 3 seconds.
 * Otherwise what the sleeping (100 + error) or the waking (200 + error) function returned. */
int scale_probe_system_cond(bool timed) {
    void *system = dlopen("/usr/lib/libSystem.B.dylib", RTLD_LAZY);
    int (*signal)(pthread_cond_t *) = (int (*)(pthread_cond_t *))dlsym(system, "pthread_cond_signal");
    probe.wait = (timed_wait)dlsym(system, timed ? "pthread_cond_timedwait_relative_np" : "pthread_cond_wait");
    if (!signal || !probe.wait) return -1;
    probe.cond = (pthread_cond_t)PTHREAD_COND_INITIALIZER;
    probe.timed = timed;
    probe.ready = probe.done = false;
    pthread_t thread;
    if (pthread_create(&thread, 0, probe_sleeper, 0)) return -2;
    pthread_detach(thread);
    while (!probe.ready) usleep(1000);
    usleep(50000);
    pthread_mutex_lock(&probe.mutex);
    int woke = signal(&probe.cond);
    pthread_mutex_unlock(&probe.mutex);
    if (woke) return 200 + woke;
    for (int i = 0; i < 300 && !probe.done; i++) usleep(10000);
    return !probe.done ? 1000 : probe.result ? 100 + probe.result : 0;
}
#else
#include <assert.h>
#include <stdio.h>
enum { Items = 200000, Pairs = 4 };
static pthread_mutex_t mutex = PTHREAD_MUTEX_INITIALIZER;
static cond_t full, empty, never;
static int count, taken, timeouts;

static void *producer(void *x) {
    for (int i = 0; i < Items; i++) {
        pthread_mutex_lock(&mutex);
        while (count == 3) test_pthread_cond_wait(&empty, &mutex);
        count++;
        test_pthread_cond_signal(&full);
        pthread_mutex_unlock(&mutex);
    }
    return 0;
}
static void *consumer(void *x) {
    struct timespec brief = {0, 20000};
    for (int i = 0; i < Items; i++) {
        pthread_mutex_lock(&mutex);
        while (count == 0) timeouts += test_pthread_cond_timedwait_relative_np(&full, &mutex, &brief) == ETIMEDOUT;
        count--, taken++;
        test_pthread_cond_signal(&empty);
        pthread_mutex_unlock(&mutex);
    }
    return 0;
}
static int asleep;
static void *all(void *x) {
    pthread_mutex_lock(&mutex);
    asleep++;
    assert(test_pthread_cond_wait(&never, &mutex) == 0);
    asleep--;
    pthread_mutex_unlock(&mutex);
    return 0;
}
int main(void) {
    pthread_t t[2 * Pairs];
    for (int i = 0; i < Pairs; i++) pthread_create(&t[i], 0, producer, 0), pthread_create(&t[Pairs + i], 0, consumer, 0);
    for (int i = 0; i < 2 * Pairs; i++) pthread_join(t[i], 0);
    assert(taken == Items * Pairs && count == 0);
    for (int i = 0; i < 2 * Pairs; i++) pthread_create(&t[i], 0, all, 0);
    for (bool ready = false; !ready;) {
        pthread_mutex_lock(&mutex);
        if ((ready = asleep == 2 * Pairs)) test_pthread_cond_broadcast(&never);
        pthread_mutex_unlock(&mutex);
    }
    for (int i = 0; i < 2 * Pairs; i++) pthread_join(t[i], 0);
    struct timespec brief = {0, 1000000};
    pthread_mutex_lock(&mutex);
    assert(test_pthread_cond_timedwait_relative_np(&never, &mutex, &brief) == ETIMEDOUT);
    assert(!((struct queue *)&full)->first && !((struct queue *)&empty)->first && !((struct queue *)&never)->first);
    printf("Condition variables: %d items, %d timeouts, nobody left asleep\n", taken, timeouts);
}
#endif
