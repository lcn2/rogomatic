/*
 * Rog-O-Matic
 * Automatically exploring the dungeons of doom.
 *
 * Copyright (C) 2008 by Anthony Molinaro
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

#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <string.h>
#include <errno.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <setjmp.h>

#include "types.h"
#include "config.h"
#include "globals.h"
#include "termtokens.h"
#include "getroguetoken.h"

#define GETLOGCHAR fgetc(logfile)
#define ISPRT(c) ((c) >= ' ' && (c) <= '~')

int number1 = 0;
int number2 = 0;

/* static declarations */
static int number3 = 0;

/* Last kind of message to echo file */
static bool cecho = false;

/* Game record file 'echo' option */
static FILE *fecho = NULL;

static void rogue_log_write_token(int ch);

static int errlog = -1; /* error log open file descriptor, or <0 ==> not open */

static int fetchnum(int ch);
static int match2(int ch1, int ch2);
static int match3(int ch1, int ch2, int ch3);
static int match4(int ch1, int ch2, int ch3, int ch4);
static int getlogtoken(void);

/*
 * rogue_log_open - open the rogomatic game log
 */
int
rogue_log_open(const char *filename)
{
    /* just return true if rogomatic game log is already open */
    if (fecho != NULL) {
        return true;
    }

    fecho = fopen(filename, "w");

    if (fecho != NULL) {
        fprintf(fecho, "Rogomatic Game Log\n\n");
        fflush(fecho);
        cecho = true;
    }

    return (fecho != NULL);
}

/*
 * rogue_log_close - close the rogomatic game log
 */
void
rogue_log_close(void)
{
    if (fecho != NULL) {
        if (logging) {
            if (cecho) {
                fprintf(fecho, "\n");
            } else {
                fprintf(fecho, "\"\n");
            }
        }

        fflush(fecho);
        fclose(fecho);
        fecho = NULL;
    }
}

/*
 * rogue_log_write_command - append a rogomatic command (to be send to rogue) to rogomatic game log
 */
void
rogue_log_write_command(int c)
{
    if (logging && fecho != NULL) {
        if (cecho) {
            fprintf(fecho, "\nC: \"%c", c);
            cecho = !cecho;
        } else {
            fprintf(fecho, "%c", c);
        }

        fflush(fecho);
    }
}

/*
 * is_token: determine if character is a special screen reading package token
 *
 * The screen reading package tokens are defined by termtokens.h.
 *
 * returns:
 *      true ==> character is a special screen reading package token
 *      false ==> character is a normal character
 */

bool
is_token(int ch)
{
    switch (ch) {
    case BS_TOK:
    case CE_TOK:
    case CL_TOK:
    case CM_TOK:
    case CR_TOK:
    case ER_TOK:
    case LF_TOK:
    case ND_TOK:
    case SE_TOK:
    case SO_TOK:
    case TA_TOK:
    case UP_TOK:
    case HM_TOK:
    case CH_TOK:
    case NU_TOK:
    case NR_TOK:
    case NL_TOK:
    case SC_TOK:
    case RC_TOK:
    case SR_TOK:
    case CB_TOK:
        return true;
    default:
        break;
    }
    return false;
}

static void
rogue_log_write_token(int ch)
{
    /* Log the tokens */
    if (logging && fecho != NULL) {
        if (!cecho) {
            fprintf(fecho, "\"\nR: ");
            cecho = !cecho;
        }

        if (ISPRT(ch)) {
            fprintf(fecho, "%c", ch);
        } else {
            switch (ch) {
            case BS_TOK:
                fprintf(fecho, "{bs}");
                break;
            case CE_TOK:
                fprintf(fecho, "{ce}");
                break;
            case CL_TOK:
                fprintf(fecho, "{ff}");
                break;
            case CM_TOK:
                fprintf(fecho, "{cm(%d,%d)}", number1, number2);
                break;
            case CR_TOK:
                fprintf(fecho, "{cr}");
                break;
            case ER_TOK:
                fprintf(fecho, "{ERRESC}");
                break;
            case LF_TOK:
                fprintf(fecho, "{lf}");
                break;
            case ND_TOK:
                fprintf(fecho, "{nd(%d)}", number1);
                break;
            case SE_TOK:
                fprintf(fecho, "{se}");
                break;
            case SO_TOK:
                fprintf(fecho, "{so}");
                break;
            case TA_TOK:
                fprintf(fecho, "{ta}");
                break;
            case UP_TOK:
                fprintf(fecho, "{up}");
                break;
            case HM_TOK:
                fprintf(fecho, "{hm}");
                break;
            case CH_TOK:
                fprintf(fecho, "{ch(%d,%d)}", number1, number2);
                break;
            case NU_TOK:
                fprintf(fecho, "{nu(%d)}", number1);
                break;
            case NR_TOK:
                fprintf(fecho, "{nr(%d)}", number1);
                break;
            case NL_TOK:
                fprintf(fecho, "{nl(%d)}", number1);
                break;
            case SC_TOK:
                fprintf(fecho, "{sc}");
                break;
            case RC_TOK:
                fprintf(fecho, "{rc}");
                break;
            case SR_TOK:
                fprintf(fecho, "{sr}");
                break;
            case CB_TOK:
                fprintf(fecho, "{cb}");
                break;
            default:
                fprintf(fecho, "{ERR%o}", (unsigned)ch);
                ch = ER_TOK;
            }
        }

        fflush(fecho);
    }
}

/* Debuglog for the frogue */
static FILE *froguelog = NULL;

void
open_frogue_debuglog(const char *dir, const char *file)
{
    char *path = NULL; /* path to open */

    /* form full path */
    path = form_path(dir, file);

    /* open the log file */
    froguelog = fopen(path, "w");
    if (froguelog == NULL) {
        fprintf(stderr, "ERROR: %s file: %s line: %d dungeon: %lu failed to open for writing: %s: %s\n", ERROR_ARGS, path,
                strerror(errno));
        exit(1);
    }

    /* free memory */
    if (path != NULL) {
        free(path);
        path = NULL;
    }
}

#define PUTDEBUGCHAR(c)          \
    {                            \
        if (froguelog != NULL) { \
            fputc(c, froguelog); \
            fflush(froguelog);   \
        }                        \
    }

void
close_frogue_debuglog(void)
{
    if (froguelog != NULL) {
        fclose(froguelog);
    }
}

/* Log from rogue */
static FILE *frogue = NULL;

void
open_frogue_fd(int frogue_fd)
{
    frogue = fdopen(frogue_fd, "r");
}

#define GETROGUECHAR fgetc(frogue);
#define UNGETROGUECHAR(c) ungetc(c, frogue);

static int
fetchnum(int ch)
{
    char num[MU_BUF + PAD]; /* +1 for paranoia */
    int ind = 1;
    bool done = false;

    /* zeroize arrays */
    memset(num, 0, sizeof(num));
    num[0] = (char)ch;

    while (!done) {
        int ch2 = GETROGUECHAR;

        if (isdigit(ch2)) {
            /* firewall */
            if (ind >= MU_BUF) {
                quit(1, ERROR_FMT "ind: %d > MU_BUF: %d\n", ERROR_ARGS, ind, MU_BUF);
                not_reached();
            }
            num[ind] = (char)ch2;
            ++ind;
            PUTDEBUGCHAR(ch2);
        } else {
            UNGETROGUECHAR(ch2);
            done = true;
        }
    }

    num[ind] = '\0';

    return atoi(num);
}

static int
match2(int ch1, int ch2)
{
    int mch1 = GETROGUECHAR;
    int mch2 = GETROGUECHAR;

    if (ch1 == mch1 && ch2 == mch2) {
        PUTDEBUGCHAR(mch1);
        PUTDEBUGCHAR(mch2);
        return 1;
    }
    UNGETROGUECHAR(mch2);
    UNGETROGUECHAR(mch1);
    return 0;
}

static int
match3(int ch1, int ch2, int ch3)
{
    int mch1 = GETROGUECHAR;
    int mch2 = GETROGUECHAR;
    int mch3 = GETROGUECHAR;

    if (ch1 == mch1 && ch2 == mch2 && ch3 == mch3) {
        PUTDEBUGCHAR(mch1);
        PUTDEBUGCHAR(mch2);
        PUTDEBUGCHAR(mch3);
        return 1;
    }
    UNGETROGUECHAR(mch3);
    UNGETROGUECHAR(mch2);
    UNGETROGUECHAR(mch1);
    return 0;
}

static int
match4(int ch1, int ch2, int ch3, int ch4)
{
    int mch1 = GETROGUECHAR;
    int mch2 = GETROGUECHAR;
    int mch3 = GETROGUECHAR;
    int mch4 = GETROGUECHAR;

    if (ch1 == mch1 && ch2 == mch2 && ch3 == mch3 && ch4 == mch4) {
        PUTDEBUGCHAR(mch1);
        PUTDEBUGCHAR(mch2);
        PUTDEBUGCHAR(mch3);
        PUTDEBUGCHAR(mch4);
        return 1;
    }
    UNGETROGUECHAR(mch4);
    UNGETROGUECHAR(mch3);
    UNGETROGUECHAR(mch2);
    UNGETROGUECHAR(mch1);
    return 0;
}

/*
   Cap-   TCap    Variable              Description
   name   Code
   am     am      auto_right_margin     terminal has automatic margins
   ???    bs      ???                   ???
   el     ce      clr_eol               clear to end of line
   clear  cl      clear_screen          clear screen and home cursor
   cup    cm      cursor_address        move to row #1 columns #2
   cols   co      columns               number of columns in a line
   lines  li      lines                 number of lines on screen or page
   smso   so      enter_standout_mode   begin standout mode
   rmso   se      exit_standout_mode    exit standout mode
   ???    pt      ???                   ???
   ht     ta      tab                   tab to next 8-space hardware tab stop
   cuu1   up      cursor_up             up one line
   db     db      memory_below          display may be retained below the screen
   xenl   xn      eat_newline_glitch    newline ignored after 80 cols (concept)
 */

/*
   Cap-   TCap    ROGUETERM  VT100
   name   Code
   am     am                                   terminal has automatic margins
   cols   co      80         80                number of columns in a line
   lines  li      24         24                number of lines on screen or page
   kbs    bs      ^H         ^H         BS_TOK backspace
   ht     ta      ^I         ^I         TA_TOK tab to next hw stop
   cr     cr      ^M         ^M         CR_TOK carriage return
   cud    cud1    ^J         ^J         LF_TOK line feed
   rmacs                     ^O                end alternate char set
   cuu1   up      ^[;        ^[[A       UP_TOK up one line
   home                      ^[[H       HM_TOK home cursor (if no cup)
   clear  cl      ^L         ^[[H^[[J   CL_TOK clear screen and home cursor
   el     ce      ^[^S       ^[[K       CE_TOK clear to end of line
   rmso   se      ^[d        ^[[m       SE_TOK exit standout mode
   smam                      ^[[?7h     AU_TOK turn on automatic margins
   smkx                      ^[[?1h^[=         enter 'keyboard_transmit' mode
   rmkx                      ^[[?1l^[>         leave 'keyboard_transmit' mode
   smso   so      ^[D        ^[[7m      SO_TOK begin standout mode
   cuf                       ^[[#C      RT_TOK move #1 characters to the right
   cub                       ^[[#D      LT_TOK move #1 characters to the left
   cup    cm      ^[a# #     ^[[#;#H    CM_TOK move to row #1 columns #2
   csr                       ^[[#;#r    CH_TOK change region to line #1 to line #2
   enacs                     ^[(B^[)0          enable alternate char set

   db     db
   xenl   xn
   ???    pt

 */

/*
 * getroguetoken: get a command from Rogue (either a character or a
 * cursor motion sequence).
 */
int
getroguetoken(void)
{
    int ch, ch2;

    if (replaying) {
        return (getlogtoken());
    }

    ch = GETROGUECHAR;
    PUTDEBUGCHAR(ch);

    if (ch == ESC) {
        /* ^[ */
        ch = GETROGUECHAR;
        PUTDEBUGCHAR(ch);

        switch (ch) {
            /* ^[ */
        case '[':
            ch2 = GETROGUECHAR;
            PUTDEBUGCHAR(ch2);

            switch (ch2) {
                /* ^[[A    UP_TOK */
            case 'A':
                ch = UP_TOK;
                break;
                /* ^[[H        HM_TOK */
                /* ^[[H^[[J    CL_TOK */
            case 'H': {
                if (match3(ESC, '[', 'J')) {
                    ch = CL_TOK;
                } else {
                    ch = HM_TOK;
                }
            } break;
            /* ^[[K        CE_TOK */
            case 'K':
                ch = CE_TOK;
                break;
                /* ^[[m        SE_TOK */
            case 'm':
                ch = SE_TOK;
                break;
                /* ^[[?7h            turn on automatic margins       */
                /* ^[[?1h^[=         enter 'keyboard_transmit' mode  */
                /* ^[[?1l^[>         leave 'keyboard_transmit' mode  */
            case '?': {
                if (match2('7', 'h')) {
                    ch = ER_TOK;
                } else if (match4('1', 'h', ESC, '=')) {
                    ch = ER_TOK;
                } else if (match4('1', 'l', ESC, '>')) {
                    ch = ER_TOK;
                } else {
                    ch = GETROGUECHAR;
                    PUTDEBUGCHAR(ch);
                    debuglog("UNRECOGNIZED 1 : ^[[?%c\n", ch);
                }
            } break;
            /* ^[[#A             up #1 lines                         */
            /* ^[[#B             down #1 lines                       */
            /* ^[[#C      RT_TOK move #1 characters to the right     */
            /* ^[[#D      LT_TOK move #1 characters to the left      */
            /* ^[[1K      CB_TOK Clear to beginning of line          */
            /* ^[[7m      SO_TOK begin standout mode */
            /* ^[[#;#H    CM_TOK move to row #1 columns #2           */
            /* ^[[#;#r    CH_TOK change region to line #1 to line #2 */
            default:

                if (isdigit(ch2)) {
                    number1 = fetchnum(ch2);
                    int nch = GETROGUECHAR;
                    PUTDEBUGCHAR(nch);

                    switch (nch) {
                    case 'm':

                        if (number1 == 7) {
                            /* Start standout mode */
                            ch = SO_TOK;
                        } else {
                            ch = ER_TOK;
                        }

                        break;

                    case 'A':
                        /* move up by number1 */
                        ch = NU_TOK;
                        break;
                    case 'B':
                        /* move down by number1 */
                        ch = ND_TOK;
                        break;
                    case 'C':
                        /* move right by number1 */
                        ch = NR_TOK;
                        break;
                    case 'D':
                        /* move left by number1 */
                        ch = NL_TOK;
                        break;
                    case 'K':

                        if (number1 == 1) {
                            /* Clear to beginning of line */
                            ch = CB_TOK;
                        } else {
                            ch = ER_TOK;
                        }

                        break;
                    case ';': {
                        int ch3 = GETROGUECHAR;
                        PUTDEBUGCHAR(ch3);

                        if (isdigit(ch3)) {
                            number2 = fetchnum(ch3);
                            int nch2 = GETROGUECHAR;
                            PUTDEBUGCHAR(nch2);

                            switch (nch2) {
                            case 'H':
                                /* move to position number1, number2 */
                                ch = CM_TOK;
                                break;
                            case 'r':
                                /* change scroll region */
                                ch = CH_TOK;
                                break;
                            case ';': {
                                int ch4 = GETROGUECHAR;
                                PUTDEBUGCHAR(ch4);

                                if (isdigit(ch4)) {
                                    number3 = fetchnum(ch4);
                                    int ch5 = GETROGUECHAR;
                                    PUTDEBUGCHAR(ch5);

                                    switch (ch5) {
                                    case 'm': {
                                        int ch6 = GETROGUECHAR;
                                        PUTDEBUGCHAR(ch6);
                                        ch = ER_TOK;
                                    } break;
                                    default:
                                        debuglog("UNRECOGNIZED 7\n");
                                        break;
                                    }
                                }
                            } break;
                            default:
                                debuglog("UNRECOGNIZED 2\n");
                                break;
                            }
                        }
                    } break;
                    default:
                        debuglog("UNRECOGNIZED 3\n");
                        break;
                    }
                } else {
                    debuglog("UNRECOGNIZED 4\n");
                }
            }

            break;
        case '(':

            if (match4('B', ESC, ')', '0')) {
                ch = ER_TOK;
            } else {
                debuglog("UNRECOGNIZED 5\n");
            }

            break;
            /* ^[7 save cursor */
        case '7':
            ch = SC_TOK;
            break;
            /* ^[8 restore cursor */
        case '8':
            ch = RC_TOK;
            break;
            /* ^[M scroll_reverse */
        case 'M':
            ch = SR_TOK;
            break;

        default:
            debuglog("UNRECOGNIZED 6 ^[%c\n", ch);
        }
    } else if (ch == ctrl('O')) {
        ch = ER_TOK;
    } else if (ch == ctrl('H')) {
        ch = BS_TOK;
    } else if (ch == ctrl('J')) {
        ch = LF_TOK;
    } else if (ch == ctrl('M')) {
        ch = CR_TOK;
    } else if (ch == ctrl('I')) {
        ch = TA_TOK;
    }

    rogue_log_write_token(ch);

    return (ch);
}

/*
 * getoldcommand: retrieve the old command from a logfile we are replaying.
 */

void
getoldcommand(char *s)
{
    int charcount = 0;
    int ch = ' ', term;
    char *startpat = "\nC: ";

    while (*startpat && (ch = GETLOGCHAR) != EOF && ch != *(startpat++)) {
        startpat = "\nC: ";
    }

    if (ch != EOF) {
        term = ch = GETLOGCHAR;

        while ((ch = GETLOGCHAR) != term && ch != EOF && charcount++ < 128) {
            *(s++) = (char)ch;
        }
    }

    *s = '\0';
}

/*
 * getlogtoken: routine to retrieve a rogue token from the log file.
 * This allows us to replay a game with all the diagnostic commands of
 * Rog-O-Matic at our disposal.                                 LGCH.
 */

static int
getlogtoken(void)
{
    bool acceptline;
    int ch = GETLOGCHAR;
    int ch1, ch2, dig;

    while (ch == NEWLINE) {
        acceptline = false;

        if ((ch = GETLOGCHAR) == 'R') {
            if ((ch = GETLOGCHAR) == ':') {
                if ((ch = GETLOGCHAR) == ' ') {
                    ch = GETLOGCHAR;
                    acceptline = true;
                }
            }
        }

        if (!acceptline) {
            while ((int)ch != NEWLINE && (int)ch != EOF) {
                ch = GETLOGCHAR;
            }
        }
    }

    if (ch == '{') {
        ch1 = GETLOGCHAR;
        ch2 = GETLOGCHAR;
        ch = GETLOGCHAR; /* Ignore the closing '}' */

        switch (ch1) {
        case 'b':
            ch = BS_TOK;
            break;
        case 'c':

            switch (ch2) {
            case 'e':
                ch = CE_TOK;
                break;
            case 'm':
                ch = CM_TOK;
                number1 = 0;

                while ((dig = GETLOGCHAR) != ',') {
                    number1 = number1 * 10 + dig - '0';
                }

                number2 = 0;

                while ((dig = GETLOGCHAR) != ')') {
                    number2 = number2 * 10 + dig - '0';
                }

                GETLOGCHAR; /* Ignore '}' */
                break;
            case 'r':
                ch = CR_TOK;
                break;
            case 'h':
                ch = CH_TOK;
                number1 = 0;

                while ((dig = GETLOGCHAR) != ',') {
                    number1 = number1 * 10 + dig - '0';
                }

                number2 = 0;

                while ((dig = GETLOGCHAR) != ')') {
                    number2 = number2 * 10 + dig - '0';
                }

                GETLOGCHAR; /* Ignore '}' */
                break;
            case 'b':
                ch = CB_TOK;
                break;
            case EOF:
                debuglog(ERROR_FMT "unexpected EOF", ERROR_ARGS);
                break;
            default:
                debuglog(ERROR_FMT "unexpected ch=%d (%c)", ERROR_ARGS, ch2, ch2);
                assert(false);
            }

            break;
        case 'f':
            ch = CL_TOK;
            break;
        case 'h':
            ch = HM_TOK;
            break;
        case 'l':
            ch = LF_TOK;
            break;
        case 'n':

            switch (ch2) {
            case 'd':
                ch = ND_TOK;
                number1 = 0;

                while ((dig = GETLOGCHAR) != ')') {
                    number1 = number1 * 10 + dig - '0';
                }

                GETLOGCHAR; /* Ignore '}' */
                break;
            case 'u':
                ch = NU_TOK;
                number1 = 0;

                while ((dig = GETLOGCHAR) != ')') {
                    number1 = number1 * 10 + dig - '0';
                }

                GETLOGCHAR; /* Ignore '}' */
                break;
            case 'r':
                ch = NR_TOK;
                number1 = 0;

                while ((dig = GETLOGCHAR) != ')') {
                    number1 = number1 * 10 + dig - '0';
                }

                GETLOGCHAR; /* Ignore '}' */
                break;
            case 'l':
                ch = NL_TOK;
                number1 = 0;

                while ((dig = GETLOGCHAR) != ')') {
                    number1 = number1 * 10 + dig - '0';
                }

                GETLOGCHAR; /* Ignore '}' */
                break;
            case EOF:
                debuglog(ERROR_FMT "unexpected EOF", ERROR_ARGS);
                break;
            default:
                debuglog(ERROR_FMT "unexpected ch=%d (%c)", ERROR_ARGS, ch2, ch2);
                assert(false);
            }

            break;
        case 's':

            switch (ch2) {
            case 'e':
                ch = SE_TOK;
                break;
            case 'o':
                ch = SO_TOK;
                break;
            case 'c':
                ch = SC_TOK;
                break;
            case 'r':
                ch = SR_TOK;
                break;
            case EOF:
                debuglog(ERROR_FMT "unexpected EOF", ERROR_ARGS);
                break;
            default:
                debuglog(ERROR_FMT "unexpected ch=%d (%c)", ERROR_ARGS, ch2, ch2);
                assert(false);
            }

            break;
        case 't':
            ch = TA_TOK;
            break;
        case 'u':
            ch = UP_TOK;
            break;
        case 'E':

            while (GETLOGCHAR != '}')
                ;

            ch = ER_TOK;
            break;
        case EOF:
            debuglog(ERROR_FMT "unexpected EOF", ERROR_ARGS);
            break;
        default:
            debuglog(ERROR_FMT "unexpected ch=%d (%c)", ERROR_ARGS, ch1, ch1);
            assert(false);
        }
    }

    return (ch);
}

void
redirect_stderr(const char *dir, const char *file)
{
    char *path = NULL; /* error log path to open */

    /* form full path to an error log */
    path = form_path(dir, file);

    /*
     * be sure that the error log exists, writable at the end of file, and mode 0644 under umask
     *
     * Even though we will freopen(3) next, we want to first open(2) the error log file
     * as this will give us better control over the file if needs to be created.
     */
    errlog = open(path, O_WRONLY | O_CREAT | O_APPEND, S_IRUSR | S_IWUSR | S_IRGRP | S_IROTH);
    if (errlog < 0) {
        fprintf(stderr, ERROR_FMT "Couldn't open error log %s: %s\n", ERROR_ARGS, path, strerror(errno));
        exit(1);
    }

    /*
     * reopen error log as stderr, appending as needed
     *
     * Too bad there isn't a fdreopen(3) function as technically there is a race between the above open(2)
     * call, and the freopen(3) call below.  On the other hand, such a call wouldn't have the open parameter
     * control we have over t above open(2) call, AND the race is do no real consequence to future stderr output.
     */
    if (freopen(path, "a", stderr) == NULL) {
        fprintf(stderr, ERROR_FMT "Couldn't freopen error log: %s onto stderr: %s\n", ERROR_ARGS, path, strerror(errno));
        exit(1);
    }

    /*
     * make sure that stderr is still unbuffered
     */
    setbuf(stderr, NULL);

    /* free memory */
    if (path != NULL) {
        free(path);
        path = NULL;
    }
}

void
close_errlog(void)
{
    if (errlog >= 0) {
        if (fclose(stderr) != 0) {
            fprintf(stderr, ERROR_FMT "Failed to fclose error log via stderr: %s\n", ERROR_ARGS, strerror(errno));
            exit(1);
        }
        (void)close(errlog); /* paranoia */
        errlog = -1;
    }
}
