/*
 * Rog-O-Matic
 * Automatically exploring the dungeons of doom.
 *
 * Copyright (C) 2008 by Anthony Molinaro
 * Copyright (C) 1985 by Appel, Jacobson, Hamey, and Mauldin.
 *
 * This file is part of Rog-O-Matic.
 *
 * Rog-O-Matic is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * Rog-O-Matic is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with Rog-O-Matic.  If not, see <http://www.gnu.org/licenses/>.
 */

/*
 * utility.c:
 *
 * This file contains all of the miscellaneous system functions which
 * determine the baud rate, time of day, etc.
 */

#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include <unistd.h>
#include <pwd.h>
#include <signal.h>
#include <string.h>
#include <sys/types.h>
#include <sys/stat.h>
#include <time.h>
#include <fcntl.h>
#include <sys/file.h>
#include <errno.h>

#include "have_strlcat.h"
#include "have_strlcpy.h"
#include "strl.h"
#include "modern_curses.h"
#include "types.h"
#include "install.h"

static void (*hstat)(int) = NULL;
static void (*istat)(int) = NULL;
static void (*pstat)(int) = NULL;
static void (*qstat)(int) = NULL;
static void (*tstat)(int) = NULL;

static bool final_newline = false; /* True is endwin_and_ncurses_cleanup() has been called */

extern unsigned long dnum; /* rogue dungeon number */
extern bool quiet;        /* True ==> quiet mode */

/*
 * rogo_baudrate: Determine the baud rate of the terminal
 */

int
rogo_baudrate(void)
{
    return (baudrate());
}

/*
 * getname: get userid of player.
 */

char *
getname(void)
{
    static char name[MU_BUF + PAD] = {'\0'}; /* +1 for paranoia */
    struct passwd *pw;

    /*
     * do not modify name if it was already set
     */
    if (name[0] != '\0') {
        return name;
    }

    /*
     * lookup the password entry relating to the real user ID of the calling process
     */
    pw = getpwuid(getuid());

    /*
     * pre-load player name with rogo-
     */
    memset(name, 0, sizeof(name)); /* paranoia */
    strlcpy(name, "rogo-", sizeof(name));

    /*
     * paranoia check
     *
     * Only use the username of the real user ID of the calling process,
     * if the username is a non-empty string
     */
    if (pw != NULL && pw->pw_name != NULL && pw->pw_name[0] != '\0') {
        strlcat(name, pw->pw_name, sizeof(name));
    } else {
        strlcat(name, "nobody", sizeof(name));
    }

    return (name);
}

/*
 * wopen: Open a file for world access.
 */

FILE *
wopen(char *fname, char *mode)
{
    mode_t oldmask;
    FILE *newlog;

    oldmask = umask(0111);
    newlog = fopen(fname, mode);
    umask(oldmask);

    return (newlog);
}

/*
 * fexists: return a boolean if the named file exists
 */

int
fexists(char *fn)
{
    struct stat pbuf;

    return (stat(fn, &pbuf) == 0);
}

/*
 * filelength: Do a stat and return the length of a file.
 */

off_t
filelength(char *f)
{
    struct stat sbuf;

    if (stat(f, &sbuf) == 0) {
        return (sbuf.st_size);
    } else {
        return (-1);
    }
}

/*
 * ncurses_delete - free up ncurses state space
 */
void
ncurses_delete(void)
{
    delwin(stdscr);
    delwin(curscr);
}

/*
 * endwin_and_ncurses_cleanup - flush output, shutdown ncurses if setup, and restore both echo + canonical mode
 */
void
endwin_and_ncurses_cleanup(void)
{
    /*
     * flush all output
     */
    fflush(stdout);
    fflush(stderr);

    /*
     * ncurses cleanup unless endwin() was already called
     */
    if (stdscr != NULL && !isendwin()) {

        /*
         * move to corner of window
         */
        mvcur(0, C - 1, R - 1, 0);

        /*
         * turn on echo and turn off raw
         */
        if (!quiet) {
            echo();     /* turn on input echo mode */
            nocbreak(); /* turn off cbreak mode - input processing only after newline */
        }

        /*
         * clean up and delete curses
         */
        if (!quiet) {
            endwin(); /* end curses terminal processing */
        }
        ncurses_delete(); /* free up ncurses state space */
    }

    /*
     * restore previously saved terminal attributes
     */
    restore_termattr(NULL);

    /*
     * output newline only once, even if this function is called several times
     *
     * NOTE: This function might be called via the atexit(3) facility, or as
     *       a result of a signal handler, or both.  As a result we have
     *       to guard against multiple calls to this function.
     */
    if (!final_newline && !quiet) {
        putchar('\n');
    }
    final_newline = true;
    fflush(stdout);
}

void
inter_endwin_and_ncurses_cleanup(int sig)
{
    endwin_and_ncurses_cleanup();
    signal(sig, SIG_DFL);
    raise(sig);
}

/*
 * critical: Disable interrupts
 */

void
critical(void)
{
    hstat = signal(SIGHUP, SIG_IGN);
    istat = signal(SIGINT, SIG_IGN);
    pstat = signal(SIGPIPE, SIG_IGN);
    qstat = signal(SIGQUIT, SIG_IGN);
    disable_alarm_use(); /* ignore SIGALRM */
    tstat = signal(SIGTERM, SIG_IGN);
}

/*
 * uncritical: Enable interrupts
 */

void
uncritical(void)
{
    if (hstat != NULL) {
        signal(SIGHUP, hstat);
    } else {
        signal(SIGHUP, SIG_DFL);
    }

    if (istat != NULL) {
        signal(SIGINT, istat);
    } else {
        signal(SIGINT, SIG_DFL);
    }

    if (pstat != NULL) {
        signal(SIGPIPE, pstat);
    } else {
        signal(SIGPIPE, SIG_DFL);
    }

    if (qstat != NULL) {
        signal(SIGQUIT, qstat);
    } else {
        signal(SIGQUIT, SIG_DFL);
    }

    enable_alarm_use(); /* enable SIGALRM if timeout timer is > 0.0 seconds */

    if (tstat != NULL) {
        signal(SIGTERM, tstat);
    } else {
        signal(SIGTERM, SIG_DFL);
    }
}

/*
 * reset_int: Set all interrupts to default
 */

void
reset_int(void)
{
    signal(SIGHUP, SIG_DFL);
    signal(SIGINT, SIG_DFL);
    signal(SIGPIPE, SIG_DFL);
    signal(SIGQUIT, SIG_DFL);
    signal(SIGALRM, SIG_DFL);
    signal(SIGTERM, SIG_DFL);
}

/*
 * int_exit: Set up a function to call if we get an interrupt
 */

void
int_exit(void (*exitproc)(int))
{
    if (signal(SIGHUP, SIG_IGN) != SIG_IGN) {
        signal(SIGHUP, exitproc);
    }

    if (signal(SIGINT, SIG_IGN) != SIG_IGN) {
        signal(SIGINT, exitproc);
    }

    if (signal(SIGPIPE, SIG_IGN) != SIG_IGN) {
        signal(SIGPIPE, exitproc);
    }

    if (signal(SIGQUIT, SIG_IGN) != SIG_IGN) {
        signal(SIGQUIT, exitproc);
    }

    if (signal(SIGALRM, SIG_IGN) != SIG_IGN) {
        signal(SIGALRM, exitproc);
    }

    if (signal(SIGTERM, SIG_IGN) != SIG_IGN) {
        signal(SIGTERM, exitproc);
    }
}

/*
 * form_path: calloc a path of a file under a directory
 *
 * If dir is NULL, then file is taken to be the full path.
 *
 * If dir is a non=NULL empty string, then RGMDIR will be used.
 *
 * The caller must free the calloc-ed return value.
 *
 * This function will never return NULL.
 *
 * This function does NOT return on error.
 */
char *
form_path(const char *dir, const char *file)
{
    char *path; /* path to open */
    size_t len; /* length of path */

    /* firewall */
    /* dir can be NULL */
    if (file == NULL) {
        quit(1, ERROR_FMT "file is NULL\n", ERROR_ARGS);
        not_reached();
    }

    /* form path */
    if (dir != NULL) {

        /*
         * empty dir string becomes RGMDIR
         */
        if (dir[0] == '\0') {
            dir = RGMDIR;
        }

        /* form full path */
        len = strlen(dir) + 1 + strlen(file);
        path = (char *) calloc(len + 1 + PAD, 1); /* +1 for NUL, +1 for paranoia */
        if (path == NULL) {
            quit(1, ERROR_FMT "failed to calloc full path for %s/%s\n", ERROR_ARGS, dir, file);
            not_reached();
        }
        snprintf(path, len + 1, "%s/%s", dir, file); /* +1 for NUL */

        /* form file as a path */
    } else {

        /* form path */
        len = strlen(file);
        path = (char *) calloc(len + 1 + PAD, 1); /* +1 for NUL, +1 for paranoia */
        if (path == NULL) {
            quit(1, ERROR_FMT "failed to calloc path for %s\n", ERROR_ARGS, file);
            not_reached();
        }
        strlcpy(path, file, len + 1);
    }

    return path;
}

/*
 * form_prefix_path: calloc a path of a file under a directory
 *
 * If dir is NULL, then file is taken to be the full path.
 *
 * The caller must free the calloc-ed return value.
 *
 * This function will never return NULL.
 *
 * This function does NOT return on error.
 */
char *
form_prefix_path(const char *dir, const char *prefix, const char *file)
{
    char *path; /* path to open */
    size_t len;    /* length of path */

    /* firewall */
    /* dir can be NULL */
    if (prefix == NULL) {
        quit(1, ERROR_FMT "prefix is NULL\n", ERROR_ARGS);
        not_reached();
    }
    if (file == NULL) {
        quit(1, ERROR_FMT "file is NULL\n", ERROR_ARGS);
        not_reached();
    }

    /* form path */
    if (dir != NULL) {

        /* form full path */
        len = strlen(dir) + 1 + strlen(prefix) + strlen(file);
        path = (char *) calloc(len + 1 + PAD, 1); /* +1 for NUL, +1 for paranoia */
        if (path == NULL) {
            quit(1, ERROR_FMT "failed to calloc full path for %s/%s\n", ERROR_ARGS, dir, file);
            not_reached();
        }
        snprintf(path, len + 1, "%s/%s%s", dir, prefix, file); /* +1 for NUL */

        /* form file as a path */
    } else {

        /* form path */
        len = strlen(prefix) + strlen(file);
        path = (char *) calloc(len + 1 + PAD, 1); /* +1 for NUL, +1 for paranoia */
        if (path == NULL) {
            quit(1, ERROR_FMT "failed to calloc path for %s\n", ERROR_ARGS, file);
            not_reached();
        }
        snprintf(path, len + 1, "%s%s", prefix, file); /* +1 for NUL */
    }

    return path;
}

/*
 * lock_file: lock a file using flock(2)
 *
 * given:
 *      caller      - name of calling function
 *      dir         - directory containing the lock file, or NULL ==> lokfil is the path
 *      lokfil      - path within dir if dir != NULL, else path of lock file
 *
 * NOTE: This function will not return if unable to obtain the lock.
 *       See test_lock_file () below to lock without quitting.
 */

int
lock_file(const char *caller, const char *dir, const char *lokfil)
{
    char *path;  /* path to open */
    int ret;     /* flock return */
    int lock_fd; /* opened locked file descriptor */

    /* firewall */
    if (caller == NULL) {
        quit(1, ERROR_FMT "caller is NULL\n", ERROR_ARGS);
        not_reached();
    }
    /* is it OK for dir == NULL */
    if (lokfil == NULL) {
        quit(1, "ERROR: caller: %s: file: %s line: %d dungeon: %lu lokfil is NULL\n", caller, __FILE__, __LINE__, dnum);
        not_reached();
    }

    /*
     * form lock path if needed
     */
    path = form_path(dir, lokfil);

    /*
     * open lock file
     */
    lock_fd = open(path, O_RDWR | O_CREAT, S_IRUSR | S_IWUSR | S_IRGRP | S_IROTH); /* mode 0644 */
    if (lock_fd < 0) {
        /* failed to open and/or create the lock file */
        quit(1, ERROR_FMT "failed to open lock file: %s: %s\n", caller, __FILE__, __LINE__, dnum, path, strerror(errno));
        not_reached();
    }

    /*
     * lock the file
     */
    ret = flock(lock_fd, LOCK_EX);
    if (ret < 0) {
        /* failed to lock */
        quit(1, ERROR_FMT "failed to lock: %s: %s\n", caller, __FILE__, __LINE__, dnum, path, strerror(errno));
        not_reached();
    }

    /* free memory */
    if (path != NULL) {
        free(path);
        path = NULL;
    }

    /*
     * return the successful lock file descriptor
     */
    return lock_fd;
}

/*
 * test_lock_file: attempt to lock a file flock(2)
 *
 * given:
 *      caller      - name of calling function
 *      dir         - directory containing the lock file, or NULL ==> lokfil is the path
 *      lokfil      - path within dir if dir != NULL, else path of lock file
 *
 * returns:
 *      <0 ==> failed to open lock file, or failed to lock open file
 *      >= 0 ==> opened locked file descriptor (lock successful)
 */

int
test_lock_file(const char *caller, const char *dir, const char *lokfil)
{
    char *path;  /* path to open */
    int ret;     /* flock return */
    int lock_fd; /* opened locked file descriptor */

    /* firewall */
    if (caller == NULL) {
        quit(1, ERROR_FMT "caller is NULL\n", ERROR_ARGS);
        not_reached();
    }
    /* is it OK for dir == NULL */
    if (lokfil == NULL) {
        quit(1, "ERROR: caller: %s: file: %s line: %d dungeon: %lu lokfil is NULL\n", caller, __FILE__, __LINE__, dnum);
        not_reached();
    }

    /*
     * form lock path if needed
     */
    path = form_path(dir, lokfil);

    /*
     * open lock file
     */
    lock_fd = open(path, O_RDWR | O_CREAT, S_IRUSR | S_IWUSR | S_IRGRP | S_IROTH); /* mode 0644 */
    if (lock_fd < 0) {
        /* free memory */
        if (path != NULL) {
            free(path);
            path = NULL;
        }
        /* return lock failure */
        return lock_fd;
    }

    /*
     * lock the file
     */
    ret = flock(lock_fd, LOCK_EX | LOCK_NB);
    if (ret < 0) {
        /* free memory */
        if (path != NULL) {
            free(path);
            path = NULL;
        }
        /* close lock file */
        close(lock_fd);
        /* return lock failure */
        return ret;
    }

    /* free memory */
    if (path != NULL) {
        free(path);
        path = NULL;
    }

    /*
     * return the successful lock file descriptor
     */
    return lock_fd;
}

/*
 * unlock_file: Unlock a lock file.
 */

void
unlock_file(const char *caller, int lock_fd)
{
    int ret; /* flock return */

    /* firewall */
    if (caller == NULL) {
        quit(1, ERROR_FMT "caller is NULL\n", ERROR_ARGS);
        not_reached();
    }

    /*
     * do nothing is lock file is not open
     */
    if (lock_fd < 0) {
        /* not open for unlocking */
        return;
    }

    /*
     * unlock
     */
    ret = flock(lock_fd, LOCK_UN);
    if (ret < 0) {
        /* failed to lock */
        quit(1, ERROR_FMT "failed to unlock\n", caller, __FILE__, __LINE__, dnum);
        not_reached();
    }

    /*
     * close the lock
     */
    (void)close(lock_fd);

    /*
     * unlock successful
     */
    return;
}

/*
 * quit: Defined for compatibility with Berkeley 4.2 system
 */

void
quit(int code, char *fmt, ...)
{
    va_list ap;

    /* pre-output newline to be on the edge of the screen before printing error message */
    fputc('\n', stderr);

    /* setup stdarg */
    va_start(ap, fmt);

    /* print error message to stderr */
    vfprintf(stderr, fmt, ap);
    fflush(stderr); /* paranoia */

    /* finish stdarg */
    va_end(ap);

    /* exit :-) */
    exit(code);
}

/*
 * stlmatch  --  match leftmost part of string
 *
 *  Usage:  i = stlmatch (big,small)
 *      int i;
 *      char *small, *big;
 *
 *  Returns 1 iff initial characters of big match small exactly;
 *  else 0.
 *
 *  HISTORY
 * 18-May-82 Michael Mauldin (mlm) at Carnegie-Mellon University
 *      Ripped out of CMU lib for Rog-O-Matic portability
 * 20-Nov-79  Steven Shafer (sas) at Carnegie-Mellon University
 *      Rewritten for VAX from Ken Greer's routine.
 *
 *  Originally from klg (Ken Greer) on IUS/SUS UNIX
 */

int
stlmatch(char *big, char *small)
{
    char *s, *b;
    s = small;
    b = big;

    do {
        if (*s == '\0') {
            return (1);
        }
    } while (*s++ == *b++);

    return (0);
}
