/* Ringo wallpaper engine: the run/stop contract the shell relies on.
 *
 * Without a compositor (CI) it checks the failure paths: a NULL image or an
 * unknown mode returns -1 with a message instead of taking the process down.
 * With WAYLAND_DISPLAY set (scripts/test-wallpaper-engine.sh runs it inside a
 * nested niri) it also checks that three runs in one process each stop cleanly
 * and that a stop with nothing running does not end the next run early.
 */
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include "wallpaper.h"

static int failures;

#define CHECK(cond, ...) do { \
	if (!(cond)) { failures++; fprintf(stderr, "FAIL %s:%d: ", __FILE__, __LINE__); \
		fprintf(stderr, __VA_ARGS__); fputc('\n', stderr); } } while (0)

static unsigned char pixels[4 * 4 * 4];
static const struct ringo_wallpaper_image image = { pixels, 4, 4 };

struct run { const char *mode; int rc; volatile int done; };

static void *
run_thread(void *arg)
{
	struct run *r = arg;
	r->rc = ringo_wallpaper_run(r->mode, &image);
	r->done = 1;
	return NULL;
}

static void
sleep_ms(long ms)
{
	struct timespec ts = { ms / 1000, (ms % 1000) * 1000000L };
	nanosleep(&ts, NULL);
}

/* Starts a run, lets it settle, checks it is still running, stops it. */
static void
run_and_stop(const char *label)
{
	struct run r = { "fill", -2, 0 };
	pthread_t t;
	pthread_create(&t, NULL, run_thread, &r);
	sleep_ms(400);
	CHECK(!r.done, "%s: run returned early (%d: %s)", label, r.rc, ringo_wallpaper_error());
	ringo_wallpaper_stop();
	pthread_join(t, NULL);
	CHECK(r.rc == 0, "%s: run returned %d (%s)", label, r.rc, ringo_wallpaper_error());
}

int
main(void)
{
	memset(pixels, 0x80, sizeof pixels);

	CHECK(ringo_wallpaper_run("fill", NULL) == -1, "NULL image must fail");
	CHECK(ringo_wallpaper_error()[0] != '\0', "NULL image must leave a message");
	CHECK(ringo_wallpaper_run("sideways", &image) == -1, "unknown mode must fail");
	CHECK(ringo_wallpaper_error()[0] != '\0', "unknown mode must leave a message");

	const char *display = getenv("WAYLAND_DISPLAY");
	if (display && *display) {
		ringo_wallpaper_stop(); /* nothing running: must not leak into the next run */
		run_and_stop("run 1");
		run_and_stop("run 2");
		run_and_stop("run 3");
	} else {
		printf("no WAYLAND_DISPLAY: run/stop checks skipped\n");
	}

	if (failures) return 1;
	printf("wallpaper engine: ok\n");
	return 0;
}
