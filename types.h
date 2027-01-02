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

#if !defined(INCLUDE_TYPES_H)
#  define INCLUDE_TYPES_H

#  include <assert.h>
#  include <stdio.h>
#  include <time.h>

/* More for documentation.  C23 has a fall-through attribute. */
#  define NOTREACHABLE
#  if !defined(__STDC_VERSION__) || __STDC_VERSION__ < 201710L
#    define FALLTHROUGH
#    define _Noreturn
#  else
#    define FALLTHROUGH __attribute__((fallthrough))
#  endif

/*
 * types.h:
 *
 * Miscellaneous Macros and Constants
 */

/*
 * We need booleans, however the ANSI C committee, in their very finite wisdom,
 * has decided to deprecate <stdbool.h>.  So for those older compiler environments
 * that still need <stdbool.h> because the bool type we need <stdbool.h>.
 *
 * For future environments where they may have removed <stdbool.h> because ANSI C
 * deprecated it, we cannot simply expect to include it.
 *
 * The ANSI C committee needs to retire and leave the C language alone.
 *
 * Because we need the bool type in the external function declarations below we
 * must include the contents of what might have been put into "bool.h", below.
 */

/*
 * standard truth :-) for pre-c23 environments without <stdbool.h>
 */
#  if __STDC_VERSION__ < 201710L

/* Avoid defines that could interfere with our ability to form a bool enum */
#    if defined(true)
#      undef true
#    endif
#    if defined(false)
#      undef false
#    endif
#    if defined(bool)
#      undef bool
#    endif

#    define _Noreturn

/* make up for the lack of a <stdbool.h> and pre-c23 bool type */
typedef enum { false = 0, true = 1 } bool;

#  elif __STDC_VERSION__ >= 201710L
#    include <stdbool.h>
#  endif

/*
 * backward compatibility
 *
 * Not all compilers support __attribute__ nor do they suuport __has_builtin.
 * For example, MSVC, TenDRAm and Little C Compiler doesn't support __attribute__.
 * Early gcc does not support __attribute__.
 *
 * Not all compilers have __has_builtin
 */
#  if !defined(__attribute__) && (defined(__cplusplus) || !defined(__GNUC__) || __GNUC__ == 2 && __GNUC_MINOR__ < 8)
#    define __attribute__(A)
#  endif
#  if !defined __has_builtin
#    define __has_builtin(x) 0
#  endif

/*
 * not_reached
 *
 * In the old days of lint, one could give lint and friends a hint by
 * placing the token NOTREACHED immediately between opening and closing
 * comments.  Modern compilers do not honor such commented tokens
 * and instead rely on features such as __builtin_unreachable
 * and __attribute__((noreturn)).
 *
 * The not_reached will either yield a __builtin_unreachable() feature call,
 * or it will call abort from stdlib.
 */
#  if __has_builtin(__builtin_unreachable)
#    define not_reached() __builtin_unreachable()
#  else
#    define not_reached() abort()
#  endif

/*
 * Paranoia padding for buffers can be turned off (set to 0) by NDEBUG,
 * and expanded to 1024 by KILOPAD when NDEBUG isn't defined.
 *
 * Defining PAD explicitly on the compile line will override
 * both use of NDEBUG, and KILOPAD.
 *
 * By default, paranoia padding is just 1.
 */
#  if !defined(PAD)
#    if defined(NDEBUG)
#      define PAD (0)
#    else
#      if defined(KILOPAD)
#        define PAD (1024)
#      else
#        define PAD (1)
#      endif
#    endif
#  endif

/* Error message prefix. */
extern unsigned long dnum;
#  define ERROR_FMT "ERROR: %s: file: %s line: %d dungeon: %lu "
#  define ERROR_ARGS __func__, __FILE__, __LINE__, dnum

/* Critical buffer sizes */

/* BIGBUF - 2K (2048) is a good size */
#  define BIGBUF 2048

/* SM_BUF MUST be smaller than BIGBUF - 1/2 BUFSIZ (1024) is a good size */
#  define SM_BUF (BIGBUF / 2)

/* TY_BUF MUST be smaller than SM_BUF - 1/2 SM_BUF (512) is a good size */
#  define TY_BUF (SM_BUF / 2)

/* MU_BUF MUST be smaller than TY_BUF - 1/2 SM_BUF (256) is a good size */
#  define MU_BUF (TY_BUF / 2)

/* R is the number of characters rows in a 24x80 character rogue screen */
#  define R (24)

/* C is the character length of row in a 24x80 character rogue screen */
#  define C (80)

/* R_C is the linear (1D) length of character rogue screen */
#  define R_C ((R) * (C))

/* Z is the number of monsters "A to Z" in a rogue game */
#  define Z (26)

/* rogue as a 3x3 grin of possible rooms on each level */
#  define RGRID (9)

/* rogue can move in one of 8 possible direction - MUST BE A POWER OF TWO */
#  define DNUM (8)

/* mask a value into a valid direction */
#  define DMASK ((DNUM) - 1)

/* Global Preprocessor constants */

#  define ILL ";'"
#  define MAXATTEMPTS (10)
#  define ROGQUIT (-2)
#  define DIED (1)
#  define FINISHED (0)
#  define SAVED (2)
#  define MAXINV (26)
#  define NONE (-1)
#  define MAXSTUFF (100)
#  define MAXMONST (40)
#  define SAVEARROWS (30)
#  define NAMSIZ (64)
#  define MAXLEV (30)
#  define MAXMON (128)
#  define SUCCESS (1)
#  define FAILURE (0)

/* GH-10 Always set an input timeout. */
#  define ROGOTIMER_SEC (1)

/*
 * Magic numbers for Invisible stalker strategies
 */

#  define INVDAM (16)
#  define INVHIT (1000)
#  define INVPRES (INVHIT - 100)
#  define INVLURK (INVPRES - 200)

/*
 * Attribute bits for the screen map: If you change this list, be sure
 * to change the flag names at the end of debug.c.   MLM
 */

typedef unsigned long ScrAttr;

#  define SCRMINIT (00000000000UL)
#  define BEEN (00000000001UL)
#  define CANGO (00000000002UL)
#  define DOOR (00000000004UL)
#  define HALL (00000000010UL)
#  define PSD (00000000020UL)
#  define ROOM (00000000040UL)
#  define SAFE (00000000100UL)
#  define SEEN (00000000200UL)
#  define SEENPOS (7UL)
#  define DEADEND (00000000400UL)
#  define STUFF (00000001000UL)
#  define TRAP (00000002000UL)
#  define ARROW (00000004000UL)
#  define TRAPDOR (00000010000UL)
#  define TELTRAP (00000020000UL)
#  define GASTRAP (00000040000UL)
#  define BEARTRP (00000100000UL)
#  define DARTRAP (00000200000UL)
#  define WATERAP (00000400000UL)
#  define MONSTER (00001000000UL)
#  define WALL (00002000000UL)
#  define USELESS (00004000000UL)
#  define SCAREM (00010000000UL)
#  define STAIRS (00020000000UL)
#  define RUNOK (00040000000UL)
#  define BOUNDARY (00100000000UL)
#  define SLEEPER (00200000000UL)
#  define EVERCLR (00400000000UL)
#  define CHOKE (01000000000UL)

#  define TOPW (0)
#  define BOTW (1)
#  define LEFTW (2)
#  define RIGHTW (3)
#  define NOTW (-1)
#  define DOORW (-2)
#  define CORNERW (-3)

#  define ROGINFINITY (10000)

#  define NOTAMOVE (-1)

#  define FORCE (1)
#  define OPTIONAL (0)

#  define NEAR (0)
#  define HERE (1)

#  define NOPRINT (0)
#  define DOPRINT (1)

#  define NOTRUNNING (0)
#  define RUNNING (1)

#  define ANY (0)
#  define RUSTPROOF (1)

/* Types of moves planned by makemove */
#  define REUSE (0)
#  define REEVAL (1)

#  define EXPLORE (1)
#  define EXPLORERUN (2)
#  define RUNTODOOR (3)
#  define RUNAWAY (4)
#  define SECRETDOOR (5)
#  define FINDSAFE (6)
#  define GOTOMOVE (7)
#  define ATTACKSLEEP (8)
#  define ARCHERYMOVE (9)
#  define UNPIN (10)
#  define UNPINEXP (11)
#  define EXPLOREROOM (12)
#  define FINDROOM (13)
#  define RESTMOVE (14)
#  define DOWNMOVE (15)
#  define RUNDOWN (16)
#  define NUMMOVES (17)

/* Version numbers */
#  define RV36A (361) /* OLDROG: Rogue 3.6 w/o wands */
#  define RV36B (362) /* CURROG: Rogue 3.6 with wands */
#  define RV52A (521) /* NEWROG: Rogue 5.2 */
#  define RV52B (522) /* Rogue 5.2 with maze rooms */
#  define RV53A (531) /* Rogue 5.3 new monsters */
#  define RV54A (544) /* Rogue 5.4.4 mystery trap */
#  define RV54B (545) /* Rogue 5.4.5 - Rogue 5.4.4 with lots of bug fixes */

#  define supported_rogue() (version >= RV54B)
#  define modern_rogue() (version >= RV52A)

/* Ways to spend time */

#  define T_OTHER (0)
#  define T_HANDLING (1)
#  define T_FIGHTING (2)
#  define T_RESTING (3)
#  define T_MOVING (4)
#  define T_EXPLORING (5)
#  define T_RUNNING (6)
#  define T_GROPING (7)
#  define T_SEARCHING (8)
#  define T_DOORSRCH (9)
#  define T_LISTLEN (10)

/* Bit value for debugging types (for debugging function dwait and
   screen message debugging).  If D_MESSAGE is set the screen must
   be at least 31x80 information displayed to fit.  */

#  define D_FATAL (00001)
#  define D_ERROR (00002)
#  define D_WARNING (00004)
#  define D_INFORM (00010)
#  define D_SEARCH (00020)
#  define D_BATTLE (00040)
#  define D_MESSAGE (00100)
#  define D_PACK (00200)
#  define D_CONTROL (00400)
#  define D_SCREEN (01000)
#  define D_MONSTER (02000)
#  define D_SAY (04000)
#  define D_ALL (01777)
#  define D_NORMAL (D_FATAL | D_ERROR)

#  define debugon(mask) (debugging |= (mask))
#  define debugoff(mask) (debugging &= (~(mask)))
#  define debug(mask) (debugging & (mask))

/* Parameters for genetic learning, knobs */
#  define K_SRCH (0)
#  define K_DOOR (1)
#  define K_REST (2)
#  define K_ARCH (3)
#  define K_EXPER (4)
#  define K_RUN (5)
#  define K_WAKE (6)
#  define K_FOOD (7)
#  define MAXKNOB (8)

/* Monster attributes */
#  define AWAKE (1)
#  define ASLEEP (2)
#  define ALL (9)
#  define HELD (10)

/* Constants for handling inventory */
#  define UNKNOWN -99

/* Pack item attributes  DR UTexas 25 Jan 84 */
#  define KNOWN (0000000001)
#  define CURSED (0000000002)
#  define ENCHANTED (0000000004)
#  define PROTECTED (0000000010)
#  define UNCURSED (0000000020)
#  define INUSE (0000000040)
#  define WORTHLESS (0000000100)

/* Miscellaneous macros */

#  define LETTER(i) ((char)((i) + 'a'))
#  define DIGIT(c) ((int)((c) - 'a'))
#  define OBJECT(c) DIGIT(c)
#  define ISDIGIT(c) ((c) >= '0' && (c) <= '9')
#  define plural(n) ((n) == 1 ? "" : "s")
#  define ordinal(n)                                                                                                    \
      ((((n) / 10) % 10 == 1) ? "th" : ((n) % 10 == 1) ? "st" : ((n) % 10 == 2) ? "nd" : ((n) % 10 == 3) ? "rd" : "th")
#  define ctrl(c) ((c) & 037)
#  define ESC ctrl('[')
#  define NEWLINE ctrl('J')
#  define abs(a) ((a) >= 0 ? (a) : -(a))
#  define max(a, b) (((a) > (b)) ? (a) : (b))
#  define min(a, b) (((a) < (b)) ? (a) : (b))
#  define between(v, a, b) ((v) < (a) ? (a) : (v) > (b) ? (b) : (v))
#  define percent(v, p) (((v) * (p)) / 100)
#  define SKIPARG        \
      while (*++(*argv)) \
          ;              \
      --(*argv)
#  define SKIPDIG(s)        \
      while (ISDIGIT(*(s))) \
      (s)++
#  define SKIPCHAR(c, s)  \
      while (*(s) == (c)) \
      (s)++
#  define SKIPTO(c, s)                \
      {                               \
          while (*(s) && *(s) != (c)) \
              (s)++;                  \
          if (*(s) == (c))            \
              (s)++;                  \
      }

/*
 * Dungeon level related macros
 */

/* deep level - historically level 18 was considered deep for some rogomatic reason */
#  define LVL_DEEP (18)

/* first level that can have an Amulet of Yendor - historically defined by rogue */
#  define LVL_AMULET (26)

/*
 * rogomatic game log
 */

#  define GAMELOG_FILENAME "gamelog" /* basename of rogomatic game log */

/*
 * Utility Macros
 */

/*
 * valrc (r,c) - test of r and c are a valid row and column location - no ERROR
 *
 * The row r, must be in 1/2 open interval: [0, R)
 * The column c, must be in 1/2 open interval: [0, C)
 *
 * For a valid r and c location:
 *      true
 *
 * else:
 *      false
 */
#  define valrc(r, c) (((r) >= 0) && ((r) < R) && ((c) >= 0) && ((c) < C))

/*
 * valr_c (r_c) - test of r_c are a valid linear (1D) screen location - no ERROR
 *
 * The linear r_c, must be in 1/2 open interval: [0, R_C)
 *
 * For a valid r_c location:
 *      true
 *
 * else:
 *      false
 */
#  define valr_c(r_c) (((r_c) >= 0) && ((r_c) < R_C))

/*
 * onrc (attribute,r,c) - test if a screen map location has certain attribute bit(s) set
 *
 * For a valid r and c location:
 *      screen map at a given location, scrmap[r][c], masked with attribute
 *
 * else:
 *      quit with ERROR message
 */
#  define onrc(attribute, r, c)                                                                                              \
      (valrc((r), (c)) ? ((ScrAttr)(attribute) & scrmap[(r)][(c)])                                                           \
                       : (quit(1, ERROR_FMT "onrc(0x%lx,%d,%d) out of range\n", ERROR_ARGS, (ScrAttr)(attribute), (r), (c)), \
                          not_reached(), 0))

/*
 * if_onrc (attribute,r,c) - test if a screen map location has certain attribute bit(s) set - no ERROR
 *
 * For a valid r and c location:
 *      screen map at a given location, scrmap[r][c], masked with attribute
 *
 * else:
 *      0
 */
#  define if_onrc(attribute, r, c) (valrc((r), (c)) ? ((ScrAttr)(attribute) & scrmap[(r)][(c)]) : 0)

/*
 * on (ScrAttr)(attribute) - test if current screen map location has certain attribute bit(s) set
 *
 * For a valid current position:
 *      current screen map location, scrmap[atlow][atcol], masked with attribute
 *
 * else:
 *      quit with ERROR message
 */
#  define on(attribute)                                                                                                     \
      (valrc((atrow), (atcol))                                                                                              \
           ? ((ScrAttr)(attribute) & scrmap[(atrow)][(atcol)])                                                              \
           : (quit(1, ERROR_FMT "on(0x%lx) at (%d,%d) out of range\n", ERROR_ARGS, (ScrAttr)(attribute), (atrow), (atcol)), \
              not_reached(), 0))
/*
 * if_on (attribute) - test if current screen map location has certain attribute bit(s) set - no ERROR
 *
 * For a valid current position:
 *      current screen map location, scrmap[atlow][atcol], masked with attribute
 *
 * else:
 *      0
 */
#  define if_on(attribute) (valrc((atrow), (atcol)) ? ((ScrAttr)(attribute) & scrmap[(atrow)][(atcol)]) : 0)

/*
 * seerc (character,r,c) - test if a given screen location is a given character
 *
 * For a valid r and c location:
 *      test if a given character is at a given screen[r][c] location
 *
 * else:
 *      quit with ERROR message
 */
#  define seerc(character, r, c)                                                                                               \
      (valrc((r), (c))                                                                                                         \
           ? ((character) == screen[(r)][(c)])                                                                                 \
           : (quit(1, ERROR_FMT "seerc('%c',%d,%d) out of range\n", ERROR_ARGS, (character), (r), (c)), not_reached(), false))

/*
 * if_seerc (character,r,c) - test if a given screen location is a given character - no ERROR
 *
 * For a valid r and c location:
 *      test if a given character is at a given screen[r][c] location
 *
 * else:
 *      false
 */
#  define if_seerc(character, r, c) (valrc((r), (c)) ? ((character) == screen[(r)][(c)]) : false)

/*
 * see (character) - test if the current screen location is a given character
 *
 * For a valid r and c location:
 *      test if a given character is at the current screen[atrow][atcol] position
 *
 * else:
 *      quit with ERROR message
 */
#  define see(character)                                                                                                          \
      (valrc((atrow), (atcol))                                                                                                    \
           ? ((character) == screen[(atrow)][(atcol)])                                                                            \
           : (quit(1, ERROR_FMT "see('%c') at (%d,%d) out of range\n", ERROR_ARGS, (character), (atrow), (atcol)), not_reached(), \
              false))

/*
 * if_see (character) - test if the current screen location is a given character - no ERROR
 *
 * For a valid r and c location:
 *      test if a given character is at the current screen[atrow][atcol] position
 *
 * else:
 *      false
 */
#  define if_see(character) (valrc((atrow), (atcol)) ? ((character) == screen[(atrow)][(atcol)]) : false)

/*
 * setrc (attribute,r,c) - set attribute bit(s) at a given screen map location
 *
 * For a valid r and c location:
 *      set attribute bit(s) at a given screen map location, scrmap[r][c]
 *
 * else:
 *      quit with ERROR message
 */
#  define setrc(attribute, r, c)                                                                                              \
      (valrc((r), (c)) ? (scrmap[r][c] |= (ScrAttr)(attribute))                                                               \
                       : (quit(1, ERROR_FMT "seerc(0x%lx,%d,%d) out of range\n", ERROR_ARGS, (ScrAttr)(attribute), (r), (c)), \
                          not_reached(), 0))

/*
 * if_setrc (attribute,r,c) - set attribute bit(s) at a given screen map location - no ERROR
 *
 * For a valid r and c location:
 *      set attribute bit(s) at a given screen map location, scrmap[r][c]
 *
 * else:
 *      0
 */
#  define if_setrc(attribute, r, c) (valrc((atrow), (atcol)) ? (scrmap[atrow][atcol] |= (ScrAttr)(attribute)) : 0)

/*
 * set (attribute) - set attribute bit(s) at the current screen map location
 *
 * For a valid r and c location:
 *      set attribute bit(s) at the current screen map location, scrmap[atlow][atcol]
 *
 * else:
 *      quit with ERROR message
 */
#  define set(attribute)                                                                                                     \
      (valrc((atrow), (atcol))                                                                                               \
           ? (scrmap[atrow][atcol] |= (ScrAttr)(attribute))                                                                  \
           : (quit(1, ERROR_FMT "set(0x%lx) at (%d,%d) out of range\n", ERROR_ARGS, (ScrAttr)(attribute), (atrow), (atcol)), \
              not_reached(), 0))

/*
 * if_set (attribute) - set attribute bit(s) at the current screen map location - no ERROR
 *
 * For a valid r and c location:
 *      set attribute bit(s) at the current screen map location, scrmap[atlow][atcol]
 *
 * else:
 *      0
 */
#  define if_set(attribute) (valrc((atrow), (atcol)) ? (scrmap[atrow][atcol] |= (ScrAttr)(attribute)) : 0)

/*
 * unsetrc (attribute,r,c) - clear attribute bit(s) at a given screen map location
 *
 * For a valid r and c location:
 *      clear attribute bit(s) at a given screen map location, SCRMAP[r][c]
 *
 * else:
 *      quit with ERROR message
 */
#  define unsetrc(attribute, r, c)                                                                                              \
      (valrc((r), (c)) ? (scrmap[(r)][(c)] &= ~(ScrAttr)(attribute))                                                            \
                       : (quit(1, ERROR_FMT "unsetrc(0x%lx,%d,%d) out of range\n", ERROR_ARGS, (ScrAttr)(attribute), (r), (c)), \
                          not_reached(), 0))

/*
 * if_unsetrc (attribute,r,c) - clear attribute bit(s) at a given screen map location - no ERROR
 *
 * For a valid r and c location:
 *      clear attribute bit(s) at a given screen map location, scrmap[r][c]
 *
 * else:
 *      0
 */
#  define if_unsetrc(attribute, r, c) (valrc((r), (c)) ? (scrmap[(r)][(c)] &= ~(ScrAttr)(attribute)) : 0)

/*
 * unset (attribute) - clear attribute bit(s) at the current screen map location
 *
 * For a valid r and c location:
 *      clear attribute bit(s) at the current screen map location, scrmap[r][c]
 *
 * else:
 *      quit with ERROR message
 */
#  define unset(attribute)                                                                                                       \
      (valrc((atrow), (atcol))                                                                                                   \
           ? (scrmap[(atrow)][(atcol)] &= ~(ScrAttr)(attribute))                                                                 \
           : (quit(1, ERROR_FMT "unsetrc(0x%lx) at (%d,%d) out of range\n", ERROR_ARGS, (ScrAttr)(attribute), (atrow), (atcol)), \
              not_reached(), 0))

/*
 * if_unset (attribute) - clear attribute bit(s) at the current screen map location - no ERROR
 *
 * For a valid r and c location:
 *      clear attribute bit(s) at the current screen map location, scrmap[r][c]
 *
 * else:
 *      0
 */
#  define if_unset(attribute) (valrc((atrow), (atcol)) ? (scrmap[(atrow)][(atcol)] &= ~(ScrAttr)(attribute)) : 0)

/*
 * direc (r,c) - give the vector from an xy difference - no ERROR
 */
#  define direc(r, c) (r > 0 ? (c > 0 ? 7 : (c < 0 ? 5 : 6)) : (r < 0 ? (c > 0 ? 1 : (c < 0 ? 3 : 2)) : (c > 0 ? 0 : 4)))

/*
 * valdir (dir) - test if direction is valid - no ERROR
 *
 * The direction, dir, must be in 1/2 open interval: [0, DNUM)
 *
 * For a valid direction:
 *      true
 *
 * else:
 *      false
 */
#  define valdir(dir) (((dir) >= 0) && ((dir) < DNUM))

/*
 * dirmask(dir) - mask a value down to a valid direction
 *
 * NOTE: The DNUM value MUST be a power, so that DMASK (DNUM-1) is a bitmask.
 */
#  define dirmask(dir) ((dir) & DMASK)

/*
 * atdrow (dir) - row number adjacent to the current location in a given direction
 *
 * For a valid direction:
 *      row number adjacent to the current location in a given direction
 *
 * else:
 *      quit with ERROR message
 */
#  define atdrow(dir)                                                                                         \
      (valdir((dir)) ? (atrow + deltr[(dir)])                                                                 \
                     : (quit(1, ERROR_FMT "atdrow(%d) out of range\n", ERROR_ARGS, (dir)), not_reached(), 0))

/*
 * is_atdrow (dir) - row number adjacent to the current location in a given direction - no ERROR
 *
 * For a valid direction:
 *      row number adjacent to the current location in a given direction
 *
 * else:
 *      0
 */
#  define if_atdrow(dir) (valdir((dir)) ? (atrow + deltr[(dir)]) : 0)

/*
 * atdcol (dir) - column number adjacent to the current location in a given direction
 *
 * For a valid direction:
 *      column number adjacent to the current location in a given direction
 *
 * else:
 *      quit with ERROR message
 */
#  define atdcol(dir)                                                                                         \
      (valdir((dir)) ? (atcol + deltc[(dir)])                                                                 \
                     : (quit(1, ERROR_FMT "atdcol(%d) out of range\n", ERROR_ARGS, (dir)), not_reached(), 0))

/*
 * if_atdcol (dir) - column number adjacent to the current location in a given direction - no ERROR
 *
 * For a valid direction:
 *      column number adjacent to the current location in a given direction
 *
 * else:
 *      0
 */
#  define if_atdcol(dir) (valdir((dir)) ? (atcol + deltc[(dir)]) : 0)

/* Define a more mnemonic string comparison */
#  define streq(s1, s2) (strcmp((s1), (s2)) == 0)

/* Monster value macros */
#  define maxhitchar(m)                                                                                              \
      (((((m) - 'A') >= 0) && (((m) - 'A') < Z)) ? (cosmic ? Level * 3 / 2 + 6 : (int)monatt[(m) - 'A'].maxdam) : 0)
#  define avghitchar(m)                                                                                              \
      (((((m) - 'A') >= 0) && (((m) - 'A') < Z)) ? (cosmic ? Level * 2 / 3 + 4 : (int)monatt[(m) - 'A'].expdam) : 0)
#  define maxhit(m) ((((m) >= 0) && ((m) < MAXMONST)) ? (maxhitchar(mlist[(m)].chr)) : 0)
#  define avghit(m) ((((m) >= 0) && ((m) < MAXMONST)) ? (avghitchar(mlist[(m)].chr)) : 0) /* times 10 */

/* Item knowledge macros   DR UTexas 25 Jan 84 */

/* itemis - test pack item for traits */
#  define itemis(obj, trait) ((((obj) >= 0) && ((obj) < MAXINV)) ? ((ScrAttr)(trait) & inven[(obj)].traits) : 0)

/* remember - set traits for pack item */
#  define remember(obj, trait) ((((obj) >= 0) && ((obj) < MAXINV)) ? (inven[(obj)].traits |= (ScrAttr)(trait)) : 0)

/* forget - clear traits for pack item */
#  define forget(obj, trait) ((((obj) >= 0) && ((obj) < MAXINV)) ? (inven[(obj)].traits &= ~(ScrAttr)(trait)) : 0)

/* The types of objects */
typedef enum { strange, food, potion, Scroll, wand, ring, hitter, thrower, missile, armor, amulet, gold, none } stuff;

typedef struct {
    int fail, win;
} probability;

typedef struct {
    double sum, sumsq, low, high;
    int count;
} statistic;

typedef struct {
    int scol, srow;
    stuff what;
} stuffrec;

typedef struct {
    int mcol, mrow, q;
    char chr;
} monrec;

typedef struct {
    double expdam, maxdam, mtokill;
} attrec;

typedef struct {
    int gamecnt, gamesum, timeswritten;
    time_t inittime;
} lrnrec;

typedef struct {
    probability wehit, theyhit, arrowhit;
    statistic htokill, damage, atokill;
    char m_name[NAMSIZ + PAD]; /* +1 for paranoia */
} ltmrec;

typedef struct {
    stuff type;
    ScrAttr traits;
    int count, phit, pdam, charges;
    char *str;
} invrec;

typedef struct {
    int activity[T_LISTLEN + PAD]; /* +1 for paranoia */
    int timestamp;
} timerec;

extern char *knob_name[MAXKNOB];

/*
 * global function declarations
 */

/* arms.c */
extern int havearmor(int k, int print, int rustproof);
extern int armorclass(int i);
extern int haveweapon(int k, int print);
extern int weaponclass(int i);
extern int havering(int k, int print);
extern int ringclass(int i);
extern int havebow(int k, int print);
extern int bowclass(int i);
extern int havemissile(void);
extern int havearrow(void);
extern void setbonuses(void);

/* command.c */
extern void move1(int d);
extern void fmove(int d);
extern void rmove(int count, int d, int mode);
extern void mmove(int d, int mode);
extern void command(int tmode, char *f, ...) __attribute__((format(printf, 2, 3)));
extern char functionchar(char *cmd);
extern int replaycommand(void);
extern void showcommand(char *cmd);

/* config.c */
extern void set_rgmdir(bool time_subpath);
extern const char *getLockFile(void);

/* database.c */
extern int findentry(char *string);
extern char *findentry_getfakename(char *string, stuff item_type);
extern char *findentry_getrealname(char *string, stuff item_type);
extern void addobj(char *codename, int pack_index, stuff item_type);
extern void useobj(char *string);
extern void infername(char *codename, char *name, stuff item_type);
extern int used(char *codename);
extern int know(char *name);
extern void dumpdatabase(void);

/* debug.c */
extern int dwait(int msgtype, const char *from, char *f, ...) __attribute__((format(printf, 3, 4)));
extern void promptforflags(void);
extern void timehistory(FILE *f, char sep);
extern void toggledebug(void);

/* debuglog.c */
extern void force_debuglog_flush(void);
extern void debuglog_open(const char *dir, const char *log);
extern void debuglog_close(void);
extern void debuglog(const char *fmt, ...) __attribute__((format(printf, 1, 2)));
extern void append_pidlog(const char *dir, const char *file);
extern void levellog_create(void);
extern void levellog_append(char *reason);

/* explore.c */
extern int genericinit(void);
extern int gotowards(int r, int c, int running);
extern int sleepvalue(int r, int c, int depth __attribute__((__unused__)), int *val, int *avd,
                      int *cont __attribute__((__unused__)));
extern int setpsd(int print);
extern int downvalue(int r, int c, int depth __attribute__((__unused__)), int *val, int *avd,
                     int *cont __attribute__((__unused__)));
extern int expruninit(void);
extern int exprunvalue(int r, int c, int depth, int *val, int *avd, int *cont);
extern int expunpininit(void);
extern int expunpinvalue(int r, int c, int depth, int *val, int *avd, int *cont);
extern int runinit(void);
extern int runvalue(int r, int c, int depth, int *val, int *avd, int *cont);
extern int unpininit(void);
extern int rundoorinit(void);
extern int rundoorvalue(int r, int c, int depth, int *val, int *avd, int *cont);
extern int secret(void);
extern int findroom(void);
extern int exploreroom(void);
extern int doorexplore(void);
extern int findsafe(void);
extern int archmonster(int m, int trns);
extern void unrest(void);
extern int movetorest(void);

/* findscore.c */
extern int findscore(char *rogue, char *roguename);

/* fork_exec.c */
extern int fork_exec(char *file, char *arglist[]);

/* getroguetoken.c */
extern int rogue_log_open(const char *filename);
extern void rogue_log_close(void);
extern void rogue_log_write_command(int c);
extern bool is_token(int ch);
extern void open_frogue_debuglog(const char *dir, const char *file);
extern void close_frogue_debuglog(void);
extern void open_frogue_fd(int frogue_fd);
extern int getroguetoken(void);
extern void getoldcommand(char *s);
extern void redirect_stderr(const char *dir, const char *file);
extern void close_errlog(void);

/* io.c */
extern void getrogue(char *waitstr, int onat);
extern void terpbot(void);
extern void dumpwalls(void);
extern void sendnow(char *f, ...) __attribute__((format(printf, 1, 2)));
extern void rogo_send(char *f, ...) __attribute__((format(printf, 1, 2)));
extern int resend(void);
extern void at(int r, int c);
extern void quitrogue(char *reason, int gld, int terminationtype);
extern void waitfor(char *mess);
extern void say(char *f, ...) __attribute__((format(printf, 1, 2)));
extern void saynow(char *f, ...) __attribute__((format(printf, 1, 2)));
extern void givehelp(void);
extern void pauserogue(void);
extern void getrogver(void);
extern int charsavail(void);
extern void redrawscreen(void);
extern void toggleecho(void);
extern void clearsendqueue(void);
extern void startreplay(FILE **logf, char *logfname);
extern void printsnap(FILE *f);
extern void dosnapshot(void);
extern void clearscreen(void);
extern char *statusline(void);

/* learn.c */
extern void initpool(int k, int m);
extern void analyzepool(int full);
extern void setknobs(int *newid, int *knb, int *best, int *avg);
extern void evalknobs(int gid, int score, int level);
extern FILE *rogo_openlog(char *genelog);
extern void rogo_closelog(void);
extern int readgenes(char *genepool);
extern void writegenes(char *genepool);

/* ltm.c */
extern void mapcharacter(char ch, char *str);
extern int addmonhist(char *monster);
extern int findmonster(char *monster);
extern void saveltm(int score);
extern void restoreltm(void);
extern void dumpmonstertable(void);
extern void analyzeltm(void);

/* mess.c */
extern void terpmes(void);
extern void infer(char *objname, stuff item_type);
extern void killed(char *monster);
extern void summary(FILE *f, char sep);
extern void versiondep(void);

/* monsters.c */
extern char *monname(int m);
extern void addmonster(int ch, int r, int c, int quiescence);
extern void deletemonster(int r, int c);
extern void dumpmonster(void);
extern void sleepmonster(void);
extern void holdmonsters(void);
extern void wakemonster(int dir);
extern int seemonster(char *monster);
extern int seeawakemonster(char *monster);
extern int monsternum(char *monster);
extern void newmonsterlevel(void);
extern int isholder(char *monster);

/* pack.c */
extern char *itemstr(int i);
extern void dumpinv(FILE *f);
extern void removeinv(int pos);
extern void deleteinv(int pos);
extern void resetinv(void);
extern void doresetinv(void);
extern int inventory(char *msgstart, char *msgend);

/* rand.c */
extern void rogo_srand(unsigned int seed);
extern int rogo_randint(int beyond);

/* replay.c */
extern void positionreplay(void);

/* rooms.c */
extern void newlevel(void);
extern void markmissingrooms(void);
extern int whichroom(int r, int c);
extern void nametrap(ScrAttr traptype, int standingonit);
extern void findstairs(int notr, int notc);
extern int downright(int *drow, int *dcol);
extern int lightroom(void);
extern int darkroom(void);
extern void currentrectangle(void);
extern void updateat(void);
extern void updatepos(int ch, int row, int col);
extern void mapinfer(void);
extern void markexplored(int row, int col);
extern int isexplored(int row, int col);
extern int haveexplored(int n);
extern void printexplored(void);
extern void inferhall(int r, int c);
extern bool canbedoor(int deadr, int deadc);
extern int mazedoor(int row, int col);
extern ScrAttr nextto(ScrAttr type, int r, int c);
extern int nexttowall(int r, int c);
extern void dumpmazedoor(void);
extern void foundnew(void);

/* search.c */
extern int makemove(int movetype, int (*evalinit)(void), int (*evaluate)(int, int, int, int *, int *, int *), int reevaluate);
extern int findmove(int movetype, int (*evalinit)(void), int (*evaluate)(int, int, int, int *, int *, int *), int reevaluate);
extern int followmap(int movetype);
extern void cancelmove(int movetype);
extern void setnewgoal(void);

/* scorefile.c */
extern void add_score(char *new_line, char *vers);
extern void dumpscore(char *vers);

/* strategy.c */
extern int strategize(void);

/* stats.c */
extern void clearprob(probability *p);
extern void addprob(probability *p, int success);
extern double prob(probability *p);
extern void parseprob(char *buf, probability *p);
extern void writeprob(FILE *f, probability *p);
extern void clearstat(statistic *s);
extern void addstat(statistic *s, int datum);
extern double mean(statistic *s);
extern double stdev(statistic *s);
extern void parsestat(char *buf, statistic *s);
extern void writestat(FILE *f, statistic *s);

/* survival.c */
extern int markcycles(int print);
extern int runaway(void);
extern int canrun(void);
extern int unpin(void);
extern int backtodoor(int dist);

/* tactics.c */
extern int handlearmor(void);
extern int handleweapon(void);
extern int quaffpotion(void);
extern int readscroll(void);
extern int handlering(void);
extern int findring(char *name);
extern int grope(int turns);
extern int findarrow(void);
extern int checkcango(int dir, int turns);
extern int godownstairs(int running);
extern int plunge(void);
extern int goupstairs(int running);
extern int restup(void);
extern int gotowardsgoal(void);
extern int gotocorner(void);
extern int light(void);
extern int shootindark(void);
extern int dinnertime(void);
extern int trywand(void);
extern int eat(void);

/* terminal.c */
extern bool save_termattr(char *dir);
extern bool restore_termattr(char *dir);

/* things.c */
extern int wear(int obj);
extern int takeoff(void);
extern int wield(int obj);
extern int drop(int obj);
extern int quaff(int obj);
extern int reads(int obj);
extern int point(int obj, int dir);
extern int hurl(int obj, int dir);
extern int puton(int obj);
extern int removering(int obj);
extern void initstufflist(void);
extern void addstuff(int ch, int row, int col);
extern void deletestuff(int row, int col);
extern void dumpstuff(void);
extern void display(char *s);
extern int prepareident(int obj, int iscroll);
extern int pickident(void);
extern int unknown(stuff otype);
extern int unidentified(stuff otype);
extern int haveother(stuff otype, int other);
extern int have(stuff otype);
extern int havenamed(stuff otype, char *name);
extern int havewand(char *name);
extern int wearing(char *name);
extern int havemult(stuff otype, char *name, int count);
extern int haveminus(void);
extern int haveuseless(void);
extern int willrust(int obj);
extern int wielding(stuff otype);
extern int hungry(void);
extern int weak(void);
extern int fainting(void);
extern int havefood(int n);

/* titlepage.c */
extern void halftimeshow(int level);

/* timer.c */
extern bool is_timer_active(void);
extern void enable_alarm_use(void);
extern void disable_alarm_use(void);
extern void set_alarm(void);
extern void clear_alarm(void);

/* utility.c */
extern int rogo_baudrate(void);
extern char *getname(void);
extern FILE *wopen(char *fname, char *mode);
extern int fexists(char *fn);
extern off_t filelength(char *f);
extern void ncurses_delete(void);
extern void endwin_and_ncurses_cleanup(void);
extern void inter_endwin_and_ncurses_cleanup(int sig __attribute__((__unused__)));
extern void critical(void);
extern void uncritical(void);
extern void reset_int(void);
extern void int_exit(void (*exitproc)(int));
extern char *form_path(const char *dir, const char *file);
extern char *form_prefix_path(const char *dir, const char *prefix, const char *file);
extern int lock_file(const char *caller, const char *dir, const char *lokfil);
extern int test_lock_file(const char *caller, const char *dir, const char *lokfil);
extern void unlock_file(const char *caller, int lock_fd);
extern void quit(int code, char *fmt, ...) __attribute__((format(printf, 2, 3))) __attribute__((noreturn));
extern int stlmatch(char *big, char *small);

/* worth.c */
extern int worth(int obj);
extern int useless(int i);

#endif
