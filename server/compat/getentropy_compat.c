#define _GNU_SOURCE

#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <stddef.h>
#include <sys/syscall.h>
#include <unistd.h>

/* Linux-only preload shim for libc getentropy() on pre-getrandom kernels. */
int getentropy(void *buffer, size_t length)
{
    typedef int (*getentropy_fn)(void *, size_t);
    const int entry_errno = errno;

    if (length > 256) {
        errno = EIO;
        return -1;
    }
    if (length == 0)
        return 0;

    /* Resolve per call: no shared initialization state or locking in this shim. */
    getentropy_fn original = (getentropy_fn)dlsym(RTLD_NEXT, "getentropy");
    errno = entry_errno;
    if (original != NULL) {
        int result = original(buffer, length);
        if (result != -1 || errno != ENOSYS)
            return result;
    }

    int fd;
    do {
        /* Raw syscalls preserve getentropy's lack of cancellation points. */
        fd = (int)syscall(SYS_openat, AT_FDCWD, "/dev/urandom", O_RDONLY | O_CLOEXEC, 0);
    } while (fd == -1 && errno == EINTR);
    if (fd == -1)
        return -1;

    unsigned char *cursor = buffer;
    size_t remaining = length;
    while (remaining != 0) {
        ssize_t count = (ssize_t)syscall(SYS_read, fd, cursor, remaining);
        if (count == -1 && errno == EINTR)
            continue;
        if (count <= 0) {
            int read_errno = count == 0 ? EIO : errno;
            /* Linux releases the fd even on close EINTR: never retry close. */
            (void)syscall(SYS_close, fd);
            errno = read_errno;
            return -1;
        }
        cursor += (size_t)count;
        remaining -= (size_t)count;
    }

    if (syscall(SYS_close, fd) == -1)
        return -1;
    errno = entry_errno;
    return 0;
}
