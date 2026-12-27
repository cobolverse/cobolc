/* Directories and positioned I/O, the way PostgreSQL uses them: mkdir, opendir/readdir (a data
 * directory is listed at every checkpoint), pread/pwrite of 8 KB pages, ftruncate, fsync of a
 * directory, rename into place, unlink and rmdir. */
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

static int cmp(const void *a, const void *b) { return strcmp(*(char *const *)a, *(char *const *)b); }

static int list(const char *dir)
{
    char *names[64]; int n = 0;
    DIR *d = opendir(dir);
    if (!d) { printf("opendir %s: %s\n", dir, strerror(errno)); return -1; }
    struct dirent *e;
    while ((e = readdir(d)) != NULL && n < 64) {
        char path[600]; struct stat st;
        snprintf(path, sizeof path, "%s/%s", dir, e->d_name);
        names[n] = malloc(300);
        snprintf(names[n], 300, "%s%s", e->d_name,
                 e->d_type == DT_DIR ? "/" : (stat(path, &st) == 0 ? "" : "?"));
        n++;
    }
    closedir(d);
    qsort(names, n, sizeof names[0], cmp);
    printf("%s:", dir);
    for (int i = 0; i < n; i++) { printf(" %s", names[i]); free(names[i]); }
    printf("\n");
    return n;
}

int main(void)
{
    if (mkdir("base", 0700) != 0 || mkdir("base/1", 0700) != 0) { printf("mkdir: %s\n", strerror(errno)); return 1; }
    /* a relation file: three 8 KB pages, written out of order with pwrite */
    int fd = open("base/1/16384", O_RDWR | O_CREAT | O_EXCL, 0600);
    if (fd < 0) { printf("open: %s\n", strerror(errno)); return 1; }
    char page[8192];
    for (int p = 2; p >= 0; p--) {
        memset(page, 'a' + p, sizeof page);
        if (pwrite(fd, page, sizeof page, (off_t)p * 8192) != 8192) { printf("pwrite: %s\n", strerror(errno)); return 1; }
    }
    off_t where = lseek(fd, 0, SEEK_CUR);      /* pwrite leaves the position alone */
    char got[3] = { 0 };
    for (int p = 0; p < 3; p++) if (pread(fd, &got[p], 1, (off_t)p * 8192 + 4000) != 1) return 1;
    struct stat st; fstat(fd, &st);
    printf("pages %.3s, position %ld, size %ld\n", got, (long)where, (long)st.st_size);
    if (ftruncate(fd, 8192) != 0) { printf("ftruncate: %s\n", strerror(errno)); return 1; }
    fstat(fd, &st);
    printf("after truncate %ld, read past end %zd\n", (long)st.st_size, pread(fd, got, 1, 9000));
    if (fsync(fd) != 0) return 1;
    close(fd);
    /* a temp file renamed into place, as PostgreSQL writes pg_control and relmapper files */
    FILE *f = fopen("base/1/pg_filenode.map.tmp", "w");
    fputs("map", f); fclose(f);
    if (rename("base/1/pg_filenode.map.tmp", "base/1/pg_filenode.map") != 0) return 1;
    /* fsync a directory: open it read-only */
    int dfd = open("base/1", O_RDONLY);
    printf("directory open %s, fsync %d\n", dfd >= 0 ? "ok" : strerror(errno), dfd >= 0 ? fsync(dfd) : -1);
    if (dfd >= 0) close(dfd);
    /* openat under a directory descriptor */
    int dd = open("base", O_RDONLY | O_DIRECTORY);
    int at = openat(dd, "1/PG_VERSION", O_WRONLY | O_CREAT, 0600);
    printf("openat %s\n", at >= 0 ? "ok" : strerror(errno));
    if (at >= 0) { if (write(at, "18\n", 3) != 3) return 1; close(at); }
    close(dd);
    int n = list("base/1") + list("base");
    unlink("base/1/16384"); unlink("base/1/pg_filenode.map"); unlink("base/1/PG_VERSION");
    printf("rmdir non-empty: %s\n", rmdir("base") == 0 ? "removed?!" : "refused");
    rmdir("base/1");
    int rd = rmdir("base");
    printf("rmdir: %d, then base %s\n", rd, access("base", F_OK) == 0 ? "is still there" : "is gone");
    return n == 8 ? 42 : 1;
}
