#!/usr/bin/env bash
#
# mstop_rogo.sh - stop rerun cycles started by mrerun_rogo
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
export SCRIPT_PID="$$"
#
export V_FLAG=0
#
export NOOP=
export DO_NOT_PROCESS=
#
export EXIT_CODE="0"
#
export UNDO=""


# NOTE: The following BASE_RGMDIR is NOT the default for rogomatic (/var/tmp/rogomatic)
#       This means you can run rogue(6) and rogomatic by hand
#       while a rogomatic rerun loop is running without interference.
#
export BASE_RGMDIR="/var/tmp/mrogo"


# usage
#
export USAGE="usage: $0
        [-h] [-v level] [-V] [-n] [-N] [-D base_rgmdir] [-u]
        ID_or_RANGE [ID_or_RANGE ...]

    -h          print help message and exit
    -v level    set verbosity level (def level: $V_FLAG)
    -V          print version string and exit
    -n          go thru the actions, but do not update any files (def: do the action)
    -N          do not process anything, just parse arguments (def: process something)

    -D base_rgmdir      base dir under which a rogo.ID sub-dirs will be used (def: $BASE_RGMDIR)
    -u                  undo - remove any existing stopfile for the given ID_or_RANGE's (def: create)

    ID_or_RANGE ...     stop under a sub-directory under base_rgmdir/rogo.ID
                             NOTE: ID_or_RANGE may be an integer >= 0, or a non-negative integer range (example: 0-7)

Exit codes:
     0         all OK
     2         -h and help string printed or -V and version string printed
     3         command line error
     4         base_rgmdir, or computed rogomatic directory is not a valid writable directory
     5         failed to create or remove a stopfile
 >= 10         internal error

$NAME version: $VERSION"


# parse command line
#
while getopts :hv:VnND:u flag; do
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

    D) BASE_RGMDIR="$OPTARG"
        ;;
    u) UNDO="-u"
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
if [[ $V_FLAG -ge 3 ]]; then
    echo "$0: debug[3]: debug level: $V_FLAG" 1>&2
fi
#
# remove the options
#
shift $(( OPTIND - 1 ));
#
# verify arg count
#
if [[ $# -lt 1 ]]; then
    echo "$0: ERROR: expected at least 1 arg, found: $#" 1>&2
    echo "$USAGE" 1>&2
    exit 3
fi


# verify the rogomatic directory
#
if [[ ! -d $BASE_RGMDIR ]]; then
    mkdir -p "$BASE_RGMDIR"
fi
if [[ ! -e $BASE_RGMDIR ]]; then
    echo "$0: ERROR: non-existent rogomatic directory path: $BASE_RGMDIR" 1>&2
    exit 4
fi
if [[ ! -d $BASE_RGMDIR ]]; then
    echo "$0: ERROR: not a directory: $BASE_RGMDIR" 1>&2
    exit 4
fi
if [[ ! -w $BASE_RGMDIR ]]; then
    echo "$0: ERROR: not a writable directory: $BASE_RGMDIR" 1>&2
    exit 4
fi


# print running info if verbose
#
# If -v 3 or higher, print exported variables in order that they were exported.
#
if [[ $V_FLAG -ge 3 ]]; then
    echo "$0: debug[3]: VERSION=$VERSION" 1>&2
    echo "$0: debug[3]: NAME=$NAME" 1>&2
    echo "$0: debug[3]: SCRIPT_PID=$SCRIPT_PID" 1>&2
    echo "$0: debug[3]: V_FLAG=$V_FLAG" 1>&2
    echo "$0: debug[3]: NOOP=$NOOP" 1>&2
    echo "$0: debug[3]: DO_NOT_PROCESS=$DO_NOT_PROCESS" 1>&2
    echo "$0: debug[3]: EXIT_CODE=$EXIT_CODE" 1>&2
    echo "$0: debug[3]: UNDO=$UNDO" 1>&2
    echo "$0: debug[3]: BASE_RGMDIR=$BASE_RGMDIR" 1>&2
    ((i=0))
    for ID_RANGE in "$@"; do
        echo "$0: debug[3]: ID_or_RANGE[$i]: $ID_RANGE" 1>&2
        ((++i))
    done
fi


# -N stops early before any processing is performed
#
if [[ -n $DO_NOT_PROCESS ]]; then
    if [[ $V_FLAG -ge 3 ]]; then
        echo "$0: debug[3]: arguments parsed, -N given, exiting 0" 1>&2
    fi
    exit 0
fi


# process each ID arg
#
for ID_RANGE in "$@"; do

    # case: ID_RANGE is of the form: ID1-ID2
    #
    if [[ $ID_RANGE =~ ^([0-9]+)-([0-9]+)$ ]]; then
        LOW_ID="${BASH_REMATCH[1]}"
        HIGH_ID="${BASH_REMATCH[2]}"
        if [[ $V_FLAG -ge 1 ]]; then
            echo "$0: debug[1]: about to process ID range: $LOW_ID thru $HIGH_ID" 1>&2
        fi

    # case: ID_RANGE is just a numeric ID
    #
    elif [[ $ID_RANGE =~ ^([0-9]+)$ ]]; then
        LOW_ID="${BASH_REMATCH[1]}"
        HIGH_ID="$LOW_ID"

    # case: invalid ID_RANGE command line arg
    #
    else
        echo "$0: Warning: ignoring invalid ID (or ID range) command line arg: $ID_RANGE" 1>&2
        EXIT_CODE="3"   # delayed: exit 3
        continue
    fi
    if [[ $LOW_ID -gt $HIGH_ID || $LOW_ID -lt 0 || $HIGH_ID -lt 0 ]]; then
        echo "$0: Warning: ignoring invalid ID range: $ID_RANGE" 1>&2
        EXIT_CODE="3"   # delayed: exit 3
        continue
    fi

    # process a valid ID_RANGE (which may just be a single ID)
    #
    for ID in $(seq "$LOW_ID" "$HIGH_ID"); do

        # setup for this ID
        #
        if [[ $V_FLAG -ge 1 ]]; then
            echo "$0: debug[1]: about to process ID: $ID" 1>&2
        fi

        # determine proper rogomatic directory for this ID
        #
        RGMDIR="$BASE_RGMDIR/rogo.$ID"

        # verify the rogomatic directory for this ID is a writable directory
        #
        if [[ ! -d $RGMDIR || ! -w $RGMDIR ]]; then
            echo "$0: Warning: skipping ID: $ID - not a writable sub-directory: $RGMDIR" 1>&2
            EXIT_CODE="5"   # delayed: exit 5
            continue
        fi

        # determine proper stopfile for this ID
        #
        STOP_FILE="$BASE_RGMDIR/rogo.$ID/.stopfile"

        # create or remove stopfile for this ID
        #
        if [[ -z $NOOP ]]; then

            # case -u: remove stopfile
            #
            if [[ -n $UNDO ]]; then
                if [[ -e $STOP_FILE ]]; then
                    rm -f "$STOP_FILE"
                    status="$?"
                    if [[ $status -ne 0 || -e $STOP_FILE ]]; then
                        echo "$0: Warning: for ID: $ID - failed to remove stopfile: $STOP_FILE" 1>&2
                        EXIT_CODE="5"   # delayed: exit 5
                        continue
                    elif [[ $V_FLAG -ge 1 ]]; then
                        echo "$0: notice: for ID: $ID - removed stopfile: $STOP_FILE" 1>&2
                    fi
                elif [[ $V_FLAG -ge 1 ]]; then
                    echo "$0: notice: for ID: $ID - nothing to undo, stopfile does not exist: $STOP_FILE" 1>&2
                fi

            # form stopfile
            #
            else
                if [[ ! -e $STOP_FILE ]]; then
                    touch "$STOP_FILE" >/dev/null 2>&1
                    if [[ ! -e $STOP_FILE ]]; then
                        echo "$0: Warning: for ID: $ID - failed to create stopfile: $STOP_FILE" 1>&2
                        EXIT_CODE="5"   # delayed: exit 5
                        continue
                    elif [[ $V_FLAG -ge 1 ]]; then
                        echo "$0: notice: for ID: $ID - created stopfile: $STOP_FILE" 1>&2
                    fi
                elif [[ $V_FLAG -ge 1 ]]; then
                    echo "$0: notice: for ID: $ID - stopfile already exists: $STOP_FILE" 1>&2
                fi
            fi

        elif [[ $V_FLAG -ge 3 ]]; then
            if [[ -n $UNDO ]]; then
                echo "$0: debug[3]: for ID: $ID - because of -n, did not attempt to remove: $STOP_FILE" 1>&2
            else
                echo "$0: debug[3]: for ID: $ID - because of -n, did not attempt to create: $STOP_FILE" 1>&2
            fi
        fi
    done
done


# All Done!!! -- Jessica Noll, Age 2
#
if [[ $V_FLAG -ge 1 ]]; then
    echo "$0: debug[1]: about to exit: $EXIT_CODE" 1>&2
fi
exit "$EXIT_CODE"
