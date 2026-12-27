/* realpath() and getcwd(), which PostgreSQL calls at startup to find its own executable and
 * share directory: the C library asks path_readlink of every part of a path, and a part that
 * isn't a link has to say so (EINVAL), or realpath gives up. */
#include <errno.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

static void show(const char *p)
{
    char out[PATH_MAX], cwd[PATH_MAX];
    if (realpath(p, out)) {
        if (!getcwd(cwd, sizeof cwd)) { printf("getcwd: %s\n", strerror(errno)); return; }
        size_t n = strlen(cwd);
        /* print it relative to the directory the test runs in, so native and COBOL agree */
        const char *rel = out;
        if (strncmp(out, cwd, n) == 0) { rel = out + n; if (*rel == '/') rel++; if (!*rel) rel = "."; }
        printf("realpath(%s) = %s\n", p, rel);
    } else
        printf("realpath(%s): %s\n", p, errno == ENOENT ? "no such file" : strerror(errno));
}

int main(void)
{
    mkdir("rp_dir", 0700);
    mkdir("rp_dir/sub", 0700);
    FILE *f = fopen("rp_dir/sub/file", "w");
    fputs("x\n", f); fclose(f);
    show("rp_dir");
    show("rp_dir/sub/file");
    show("rp_dir/./sub/../sub/file");
    show("rp_dir/missing");
    char buf[16];
    ssize_t r = readlink("rp_dir/sub/file", buf, sizeof buf);
    printf("readlink of a plain file: %zd, %s\n", r, r < 0 && errno == EINVAL ? "EINVAL" : "?");
    unlink("rp_dir/sub/file"); rmdir("rp_dir/sub"); rmdir("rp_dir");
    return 42;
}
