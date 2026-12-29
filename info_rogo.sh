#!/usr/bin/env bash
#
# info_rogo.sh - print information about a rogomatic rerun history
#
# Copyright (c) 2026 by Landon Curt Noll.  All Rights Reserved.
#
# Permission to use, copy, modify, and distribute this software and
# its documentation for any purpose and without fee is hereby granted,
# provided that the above copyright, this permission notice and text
# this comment, and the disclaimer below appear in all of the following:
#
#       supporting documentation
#       source copies
#       source works derived from this source
#       binaries derived from this source or from derived source
#
# LANDON CURT NOLL DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE,
# INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO
# EVENT SHALL LANDON CURT NOLL BE LIABLE FOR ANY SPECIAL, INDIRECT OR
# CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF
# USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR
# OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR
# PERFORMANCE OF THIS SOFTWARE.
#
# chongo (Landon Curt Noll) /\oo/\
#
# http://www.isthe.com/chongo/index.html
# https://github.com/lcn2
#
# Share and enjoy!  :-)


# setup
#
export VERSION="2.0.0 2026-12-28"
NAME=$(basename "$0")
export NAME
#
export V_FLAG=0
#
export NOOP=
export DO_NOT_PROCESS=
#
ROGUE_TOOL=$(type -P rogue)
if [[ -x ../rogue5.4/rogue ]]; then
    ROGUE_TOOL="../rogue5.4/rogue"
elif [[ -x ./rogue ]]; then
    ROGUE_TOOL="./rogue"
fi
export ROGUE_TOOL

# NOTE: The following RGMDIR is NOT the default for rogomatic (/var/tmp/rogomatic)
#       This is the default value used by rerun_rogo and run_rogo
#
export RGMDIR="/var/tmp/rogo"


# usage
#
export USAGE="usage: $0 [-h] [-v level] [-V] [-n] [-N] [-f rogue] [-D rgmdir]

    -h          print help message and exit
    -v level    set verbosity level (def level: $V_FLAG)
    -V          print version string and exit
    -n          go thru the actions, but do not update any files (def: do the action)
    -N          do not process anything, just parse arguments (def: process something)

    -f rogue    path to rogue (def: $ROGUE_TOOL)
    -D rgmdir   rogomatic directory used by rerun_rogo and run_rogo (def: $RGMDIR)

Exit codes:
     0         all OK
     2         -h and help string printed or -V and version string printed
     3         command line error
     5         missing a critical tool
     6         problems found with or in the rogomatic directory
 >= 10         internal error

$NAME version: $VERSION"


# parse command line
#
while getopts :hv:VnNf:D: flag; do
  case "$flag" in
    h) echo "$USAGE"
        exit 2
        ;;
    v) V_FLAG="$OPTARG"
        ;;
    V) echo "$VERSION"
        exit 2
        ;;
    n) NOOP="-n"
        ;;
    N) DO_NOT_PROCESS="-N"
        ;;

    f) ROGUE_TOOL="$OPTARG"
        ;;
    D) RGMDIR="$OPTARG"
        ;;

    \?) echo "$0: ERROR: invalid option: -$OPTARG" 1>&2
        echo 1>&2
        echo "$USAGE" 1>&2
        exit 3
        ;;
    :) echo "$0: ERROR: option -$OPTARG requires an argument" 1>&2
        echo 1>&2
        echo "$USAGE" 1>&2
        exit 3
        ;;
    *) echo "$0: ERROR: unexpected value from getopts: $flag" 1>&2
        echo 1>&2
        echo "$USAGE" 1>&2
        exit 3
        ;;
  esac
done
if [[ $V_FLAG -ge 1 ]]; then
    echo "$0: debug[1]: debug level: $V_FLAG" 1>&2
fi
#
# remove the options
#
shift $(( OPTIND - 1 ));
#
# verify arg count
#
if [[ $# -ne 0 ]]; then
    echo "$0: ERROR: expected 0 args, found: $#" 1>&2
    echo "$USAGE" 1>&2
    exit 3
fi


# verify the rogomatic directory
#
if [[ ! -d $RGMDIR && -z $NOOP ]]; then
    mkdir -p "$RGMDIR"
fi
if [[ ! -e $RGMDIR ]]; then
    echo "$0: ERROR: non-existent rogomatic directory path: $RGMDIR" 1>&2
    exit 6
fi
if [[ ! -d $RGMDIR ]]; then
    echo "$0: ERROR: not a directory: $RGMDIR" 1>&2
    exit 6
fi
if [[ ! -w $RGMDIR ]]; then
    echo "$0: ERROR: not a writable directory: $RGMDIR" 1>&2
    exit 6
fi


# verify coredump directory
#
export COREDUMP_DIR="$RGMDIR/coredump"
if [[ -z $NOOP ]]; then
    if [[ ! -d $COREDUMP_DIR ]]; then
        mkdir -p "$COREDUMP_DIR"
    fi
    if [[ ! -e $COREDUMP_DIR ]]; then
        echo "$0: ERROR: non-existent rogomatic core dump directory path: $COREDUMP_DIR" 1>&2
        exit 6
    fi
    if [[ ! -d $COREDUMP_DIR ]]; then
        echo "$0: ERROR: rogomatic core dump is not a directory: $COREDUMP_DIR" 1>&2
        exit 6
    fi
    if [[ ! -w $COREDUMP_DIR ]]; then
        echo "$0: ERROR: not a writable rogomatic core directory: $COREDUMP_DIR" 1>&2
        exit 6
    fi
elif [[ -e $COREDUMP_DIR && ! -d $COREDUMP_DIR ]]; then
    echo "$0: ERROR: rogomatic core dump is not a directory: $COREDUMP_DIR" 1>&2
    exit 6
fi


# verify that the rogue tool is executable
#
if [[ ! -e $ROGUE_TOOL ]]; then
    echo "$0: Warning: rogue does not exist: $ROGUE_TOOL" 1>&2
    exit 5
fi
if [[ ! -f $ROGUE_TOOL ]]; then
    echo "$0: Warning: rogue is not a regular file: $ROGUE_TOOL" 1>&2
    exit 5
fi
if [[ ! -x $ROGUE_TOOL ]]; then
    echo "$0: Warning: rogue is not an executable file: $ROGUE_TOOL" 1>&2
    exit 5
fi


# print running info if verbose
#
# If -v 3 or higher, print exported variables in order that they were exported.
#
if [[ $V_FLAG -ge 3 ]]; then
    echo "$0: debug[3]: VERSION=$VERSION" 1>&2
    echo "$0: debug[3]: NAME=$NAME" 1>&2
    echo "$0: debug[3]: V_FLAG=$V_FLAG" 1>&2
    echo "$0: debug[3]: NOOP=$NOOP" 1>&2
    echo "$0: debug[3]: DO_NOT_PROCESS=$DO_NOT_PROCESS" 1>&2
    echo "$0: debug[3]: ROGUE_TOOL=$ROGUE_TOOL" 1>&2
    echo "$0: debug[3]: RGMDIR=$RGMDIR" 1>&2
    echo "$0: debug[3]: COREDUMP_DIR=$COREDUMP_DIR" 1>&2
fi


# -N stops early before any processing is performed
#
if [[ -n $DO_NOT_PROCESS ]]; then
    if [[ $V_FLAG -ge 3 ]]; then
        echo "$0: debug[3]: arguments parsed, -N given, exiting 0" 1>&2
    fi
    exit 0
fi


# print the number of games that have reached a given maximum level
#
printf "level\tdeaths\tpercent drop\n"
if [[ -f $RGMDIR/total.lvllog ]]; then
    grep '^[0-9]' "$RGMDIR/total.lvllog" | grep -v ' \.\.\.$' | awk '{ print $5;}' |
        LC_ALL=C sort -n |
        uniq -c |
        awk 'BEGIN { prev=0; } \
             NF == 2 { if (prev>0) { diff=$1-prev;  printf("%d\t%d\t%5.1f\n", $2, $1, -diff*100.0/prev); } \
                   else { printf("%d\t%d\n", $2, $1); } prev=$1; }'
else
    echo "# no games found"
fi


# print rogue scoreboard
#
"$ROGUE_TOOL" -s "$RGMDIR/rogue.scr" </dev/null 2>/dev/null | grep -v 'Score Name'


# gather stats
#
if [[ -f $RGMDIR/total.lvllog ]]; then
    AMULET_COUNT=$(awk 'BEGIN { amulet=""; count=0; } \
      $1 !~ /^[0-9]{10}/ { if (amulet == ",") { ++count; amulet=""; } } \
      $1 ~ /^[0-9]{10}/ { amulet = $17; } \
      END { print count; }' < "$RGMDIR/total.lvllog")
else
    AMULET_COUNT=0
fi
GOODGAME_COUNT=$(find "$RGMDIR" -name 'goodgame.*' -print 2>/dev/null | wc -l | tr -d ' ')
if [[ -z $GOODGAME_COUNT ]]; then
    GOODGAME_COUNT=0
fi
if [[ -f $RGMDIR/unstuck.log ]]; then
    HUNG_COUNT=$(grep -c stalled "$RGMDIR/unstuck.log" 2>/dev/null)
    LOOP_COUNT=$(grep -c 'player looping' "$RGMDIR/unstuck.log" 2>/dev/null)
else
    HUNG_COUNT=0
    LOOP_COUNT=0
fi
if [[ -d $COREDUMP_DIR ]]; then
    CODEDUMP_COUNT=$(find "$COREDUMP_DIR" -mindepth 1 -maxdepth 1 -name 'crash.*' 2>/dev/null | wc -l | tr -d ' ')
    if [[ -z $CODEDUMP_COUNT ]]; then
        CODEDUMP_COUNT=0
    fi
else
    CODEDUMP_COUNT=0
fi
if [[ -f $RGMDIR/total.lvllog ]]; then
    TOTAL_COUNT=$(grep -c -v ' \.\.\.$' "$RGMDIR/total.lvllog" 2>/dev/null)
else
    TOTAL_COUNT=0
fi


# count types of games
#
echo "game count: amulet good hung loops core total: " \
     "$AMULET_COUNT $GOODGAME_COUNT $HUNG_COUNT $LOOP_COUNT $CODEDUMP_COUNT $TOTAL_COUNT"


# All Done!!! -- Jessica Noll, Age 2
#
exit 0
