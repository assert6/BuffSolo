#define _GNU_SOURCE
/* Deterministic fault injection for control flow, never a production RNG.
 * Build: cc -std=c11 -Wall -Wextra -Werror -fsanitize=address,undefined 
 *        test_getentropy_compat.c -o /tmp/test_getentropy_compat
 * The production LD_PRELOAD path also requires a separate Linux integration run.
 */
#include <assert.h>
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stddef.h>
#include <stdio.h>
#include <string.h>
#include <sys/syscall.h>
#include <unistd.h>

static long intercepted_syscall(long operation, ...);
static void *intercepted_dlsym(void *handle, const char *name);
#define syscall intercepted_syscall
#define dlsym intercepted_dlsym
#define getentropy compat_getentropy
#include "getentropy_compat.c"
#undef getentropy
#undef dlsym
#undef syscall

static int libc_error, missing_symbol, libc_calls, lookups, opens, reads, closes;
static int open_interrupts, open_error, close_error;
static long read_steps[16];
static int read_errors[16], read_count, read_index;
static unsigned char *expected_buffer;
static size_t expected_length, offset;
static int checks;

static int original_getentropy(void *buffer, size_t length)
{
    ++libc_calls;
    assert(buffer == expected_buffer && length == expected_length);
    if (libc_error) { errno = libc_error; return -1; }
    memset(buffer, 0xa5, length);
    return 0;
}

static void *intercepted_dlsym(void *handle, const char *name)
{
    ++lookups;
    assert(handle == RTLD_NEXT && strcmp(name, "getentropy") == 0);
    errno = ERANGE; /* Resolver must not leak errno into original or success. */
    return missing_symbol ? NULL : (void *)original_getentropy;
}

static long intercepted_syscall(long operation, ...)
{
    va_list arguments;
    va_start(arguments, operation);
    long result;
    if (operation == SYS_openat) {
        ++opens;
        assert(va_arg(arguments, int) == AT_FDCWD);
        assert(strcmp(va_arg(arguments, const char *), "/dev/urandom") == 0);
        assert(va_arg(arguments, int) == (O_RDONLY | O_CLOEXEC));
        assert(va_arg(arguments, int) == 0);
        if (open_interrupts-- > 0) { errno = EINTR; result = -1; }
        else if (open_error) { errno = open_error; result = -1; }
        else result = 55;
    } else if (operation == SYS_read) {
        ++reads;
        assert(va_arg(arguments, int) == 55);
        unsigned char *cursor = va_arg(arguments, unsigned char *);
        size_t remaining = va_arg(arguments, size_t);
        assert(cursor == expected_buffer + offset);
        assert(remaining == expected_length - offset);
        assert(read_index < read_count);
        result = read_steps[read_index];
        if (result < 0) errno = read_errors[read_index];
        else if (result > 0) {
            assert((size_t)result <= remaining);
            memset(cursor, (int)(0x30 + read_index), (size_t)result);
            offset += (size_t)result;
        }
        ++read_index;
    } else if (operation == SYS_close) {
        ++closes;
        assert(va_arg(arguments, int) == 55);
        if (close_error) { errno = close_error; result = -1; }
        else { errno = EBUSY; result = 0; }
    } else { assert(!"unexpected syscall"); result = -1; }
    va_end(arguments);
    return result;
}

static void reset(unsigned char *buffer, size_t length)
{
    libc_error = ENOSYS; missing_symbol = libc_calls = lookups = 0;
    opens = reads = closes = open_interrupts = open_error = close_error = 0;
    read_count = 1; read_index = 0; offset = 0;
    memset(read_steps, 0, sizeof read_steps);
    memset(read_errors, 0, sizeof read_errors);
    read_steps[0] = (long)length;
    expected_buffer = buffer; expected_length = length;
    if (buffer) memset(buffer, 0xcc, length <= 256 ? length : 256);
    errno = EDOM;
}

static void verify(int condition) { ++checks; assert(condition); }

int main(void)
{
    unsigned char buffer[258];
    reset(NULL, 0);
    verify(compat_getentropy(NULL, 0) == 0 && errno == EDOM);
    verify(lookups == 0 && opens == 0);

    reset(buffer, 257);
    verify(compat_getentropy(buffer, 257) == -1 && errno == EIO);
    verify(lookups == 0 && opens == 0 && buffer[0] == 0xcc);

    reset(buffer, (size_t)-1);
    verify(compat_getentropy(buffer, (size_t)-1) == -1 && errno == EIO);
    verify(lookups == 0 && opens == 0);

    reset(buffer, 256); libc_error = 0;
    verify(compat_getentropy(buffer, 256) == 0 && errno == EDOM);
    verify(libc_calls == 1 && opens == 0 && buffer[255] == 0xa5);

    const int errors[] = {EPERM, EIO, EFAULT, EINTR, EAGAIN};
    for (size_t index = 0; index < sizeof errors / sizeof errors[0]; ++index) {
        reset(buffer, 32); libc_error = errors[index];
        verify(compat_getentropy(buffer, 32) == -1 && errno == errors[index]);
        verify(opens == 0 && reads == 0 && closes == 0);
    }

    reset(buffer, 256); buffer[256] = 0x77;
    verify(compat_getentropy(buffer, 256) == 0 && errno == EDOM);
    verify(opens == 1 && reads == 1 && closes == 1 && buffer[255] != 0xcc && buffer[256] == 0x77);

    reset(buffer, 8); missing_symbol = 1;
    verify(compat_getentropy(buffer, 8) == 0 && errno == EDOM);
    verify(libc_calls == 0 && opens == 1 && closes == 1);

    reset(buffer, 12); open_interrupts = 2;
    read_count = 5;
    read_steps[0] = -1; read_errors[0] = EINTR;
    read_steps[1] = 3;
    read_steps[2] = -1; read_errors[2] = EINTR;
    read_steps[3] = 2;
    read_steps[4] = 7;
    verify(compat_getentropy(buffer, 12) == 0 && errno == EDOM);
    verify(opens == 3 && reads == 5 && closes == 1 && offset == 12);
    verify(buffer[0] == 0x31 && buffer[3] == 0x33 && buffer[5] == 0x34 && buffer[11] == 0x34);

    const int open_errors[] = {ENOENT, EACCES, EMFILE};
    for (size_t index = 0; index < sizeof open_errors / sizeof open_errors[0]; ++index) {
        reset(buffer, 8); open_error = open_errors[index];
        verify(compat_getentropy(buffer, 8) == -1 && errno == open_errors[index]);
        verify(opens == 1 && reads == 0 && closes == 0);
    }

    reset(buffer, 8); read_steps[0] = 0; close_error = EINTR;
    verify(compat_getentropy(buffer, 8) == -1 && errno == EIO);
    verify(reads == 1 && closes == 1 && buffer[0] == 0xcc);

    reset(buffer, 8); read_count = 2; read_steps[0] = 3; read_steps[1] = 0;
    verify(compat_getentropy(buffer, 8) == -1 && errno == EIO);
    verify(offset == 3 && buffer[3] == 0xcc && closes == 1);

    reset(buffer, 8); read_count = 2; read_steps[0] = 3; read_steps[1] = -1;
    read_errors[1] = EFAULT; close_error = EBADF;
    verify(compat_getentropy(buffer, 8) == -1 && errno == EFAULT);
    verify(offset == 3 && closes == 1);

    const int close_errors[] = {EINTR, EIO, EBADF};
    for (size_t index = 0; index < sizeof close_errors / sizeof close_errors[0]; ++index) {
        reset(buffer, 8); close_error = close_errors[index];
        verify(compat_getentropy(buffer, 8) == -1 && errno == close_errors[index]);
        verify(offset == 8 && closes == 1);
    }

    printf("GETENTROPY_INDEPENDENT_REVIEW: %d checks passed\n", checks);
    return 0;
}

