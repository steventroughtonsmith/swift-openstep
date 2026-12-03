/* Provided 2026 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose. */
/* Private file-queue executor, launched from the existing graphical login.
 * It installs no service and does not change the VM's lifecycle or settings.
 */
#if defined(__APPLE__)
#define _DARWIN_C_SOURCE 1
#endif
#if defined(OPENSTEP_NATIVE_TARGET)
#define _NEXT_SOURCE 1
#endif
#include <sys/types.h>
#include <sys/stat.h>
#include <sys/file.h>
#include <sys/wait.h>
#include <sys/time.h>
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <errno.h>
#if defined(OPENSTEP_NATIVE_TARGET)
#include <sys/param.h>
#include <sys/vfs.h>
extern int statfs(const char *, struct statfs *);
#define S_ISDIR(mode) (((mode) & S_IFMT) == S_IFDIR)
#else
#include <sys/statvfs.h>
#endif

#define MAX_JOB_LOG_BYTES (1024 * 1024)
#define MIN_FREE_BYTES (16 * 1024 * 1024)
#define MAX_ACTIVE_JOBS 4

/* OPENSTEP's default libc uses BSD structures, not its POSIX compatibility ABI. */
#if defined(OPENSTEP_NATIVE_TARGET)
typedef union wait JobStatus;
#define JOB_EXIT_CODE(status) ((status).w_retcode)
#define JOB_TERM_SIGNAL(status) ((status).w_termsig)
static int wait_child(JobStatus *status, int options) { return wait3(status, options, 0); }
#else
typedef int JobStatus;
#define JOB_EXIT_CODE(status) WEXITSTATUS(status)
#define JOB_TERM_SIGNAL(status) WTERMSIG(status)
static int wait_child(JobStatus *status, int options) { return waitpid(-1, status, options); }
#endif

static char root[1024];
static int agent_lock = -1;
static int active_jobs = 0;
static volatile int reload_agent = 0, stop_agent = 0;
static void reload_handler(int signal_number) { (void)signal_number; reload_agent = 1; }
static void stop_handler(int signal_number) { (void)signal_number; stop_agent = 1; }
static void path(char *out, const char *name)
{
	sprintf(out, "%s/%s", root, name);
}
static void write_number(const char *name, int value)
{
	char filename[1200];
	FILE *file;
	path(filename, name);
	file = fopen(filename, "w");
	if (file) { fprintf(file, "%d\n", value); fclose(file); }
}
static int valid_job(const char *name)
{
	int length = strlen(name), i;
	if (length != 26 || strncmp(name, "job-", 4) || strcmp(name + 20, ".ready")) return 0;
	for (i = 4; i < 20; ++i) if (!strchr("0123456789abcdef", name[i])) return 0;
	return 1;
}
static int has_disk_reserve(void)
{
#if defined(OPENSTEP_NATIVE_TARGET)
	struct statfs space;
	if (statfs(root, &space) || space.f_bavail < 0 || space.f_bsize <= 0) return 0;
	return (double)space.f_bavail * space.f_bsize >= MIN_FREE_BYTES + MAX_ACTIVE_JOBS * MAX_JOB_LOG_BYTES;
#else
	struct statvfs space;
	if (statvfs(root, &space)) return 0;
	return (double)space.f_bavail * space.f_frsize >= MIN_FREE_BYTES + MAX_ACTIVE_JOBS * MAX_JOB_LOG_BYTES;
#endif
}
static void run_job(const char *name)
{
	char ready[1200], running[1200], output[1200], base[64], filename[80];
	int worker, child;
	int fd, exit_code = 127, channels[2], count, remaining = MAX_JOB_LOG_BYTES;
	JobStatus status;
	char buffer[4096];
	const char *shell;
	strncpy(base, name, 20); base[20] = 0;
	path(ready, name);
	sprintf(filename, "%s.running", base); path(running, filename);
	if (rename(ready, running)) return;
	if (!has_disk_reserve()) {
		sprintf(filename, "%s.status", base); write_number(filename, 75);
		return;
	}
	worker = fork();
	if (worker < 0) { rename(running, ready); return; }
	if (worker) {
		++active_jobs;
		sprintf(filename, "%s.pid", base); write_number(filename, worker);
		return;
	}
	if (agent_lock >= 0) close(agent_lock);
	signal(SIGCHLD, SIG_DFL);
	sprintf(filename, "%s.output", base); path(output, filename);
	fd = open(output, O_WRONLY | O_CREAT | O_TRUNC, 0600);
	if (fd < 0) _exit(1);
	if (pipe(channels)) { close(fd); _exit(1); }
	child = fork();
	if (!child) {
		close(channels[0]);
		dup2(channels[1], 1); dup2(channels[1], 2);
		if (channels[1] > 2) close(channels[1]);
		close(fd);
		shell = getenv("OPENSTEP_AUTOMATION_SHELL");
		if (!shell) shell = "/usr/bin/bash";
		execl(shell, "bash", "--noprofile", "--norc", running, (char *)0);
		perror("job exec"); _exit(127);
	}
	close(channels[1]);
	for (;;) {
		int written = 0, keep;
		count = read(channels[0], buffer, sizeof(buffer));
		if (count < 0 && errno == EINTR) continue;
		if (count <= 0) break;
		keep = count < remaining ? count : remaining;
		while (written < keep) {
			int result = write(fd, buffer + written, keep - written);
			if (result < 0 && errno == EINTR) continue;
			if (result <= 0) { remaining = 0; break; }
			written += result;
		}
		remaining -= written;
	}
	close(channels[0]); close(fd);
	if (child > 0) {
		int result;
		do { result = wait_child(&status, 0); } while (result < 0 && errno == EINTR);
		if (result > 0) exit_code = WIFEXITED(status) ? JOB_EXIT_CODE(status) : 128 + JOB_TERM_SIGNAL(status);
	}

	sprintf(filename, "%s.status", base);
	write_number(filename, exit_code);
	_exit(0);
}
int main(int argc, char **argv)
{
	char filename[1200];
	int lockfd;
	FILE *requests;
	char request[80];
	struct timeval delay;
	struct stat directory_status;
	JobStatus child_status;
	const char *directory_name = argc > 1 ? argv[1] : "/tmp/swift-openstep-automation";
	if (strlen(directory_name) > sizeof(root) - 1) return 2;
	strcpy(root, directory_name);
	umask(077);
	if (mkdir(root, 0700) && errno != EEXIST) { perror("agent directory"); return 2; }
	if (lstat(root, &directory_status) || !S_ISDIR(directory_status.st_mode) || directory_status.st_uid != getuid() || (directory_status.st_mode & 077)) {
		fprintf(stderr, "Agent directory must be private and owned by the current user\n");
		return 2;
	}
	path(filename, "agent.lock");
	lockfd = open(filename, O_RDWR | O_CREAT, 0600);
	if (lockfd < 0 || flock(lockfd, LOCK_EX | LOCK_NB)) return 2;
	fcntl(lockfd, F_SETFD, 1);
	agent_lock = lockfd;
	signal(SIGUSR1, reload_handler);
	signal(SIGTERM, stop_handler);
	signal(SIGCHLD, SIG_DFL);
	write_number("agent.pid", getpid());
	write_number("agent.ready", 1);
	path(filename, "requests");
	requests = fopen(filename, "a");
	if (!requests) return 2;
	fclose(requests);
	requests = fopen(filename, "r");
	if (!requests) return 2;
	while (!stop_agent && (!reload_agent || active_jobs > 0)) {
		while (wait_child(&child_status, WNOHANG) > 0) { if (active_jobs > 0) --active_jobs; }
		clearerr(requests);
		while (!reload_agent && active_jobs < MAX_ACTIVE_JOBS && fgets(request, sizeof(request), requests)) {
			int length = strlen(request);
			if (length && request[length - 1] == '\n') request[--length] = 0;
			if (valid_job(request)) run_job(request);
		}
		delay.tv_sec = 0; delay.tv_usec = 250000;
		select(0, 0, 0, 0, &delay);
	}
	fclose(requests);
	close(lockfd);
	if (reload_agent) {
		execv(argv[0], argv);
		perror("agent reload");
	}
	path(filename, "agent.ready");
	unlink(filename);
	return 0;
}
