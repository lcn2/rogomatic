#!/usr/bin/env bash
#
# minfo_rogo.sh - print information about multiple rogomatic rerun histories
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
export CAP_Z_FLAG=
export ROGUE_TOOL=
export INFO_ROGO_TOOL=


# NOTE: The following BASE_RGMDIR is NOT the default for rogomatic (/var/tmp/rogomatic)
#       This means you can run rogue(6) and rogomatic by hand
#       while a rogomatic rerun loop is running without interference.
#
export BASE_RGMDIR="/var/tmp/mrogo"


# find_progs - find info_rogo executable
#
# We search the local directory and along $PATH unless -Z is given.
#
# usage:
#       find_progs
#
# returns:
#       0 ==> all is OK
#       1 ==> info_rogo was not found or is not executable
#
function find_progs
{
    # find info_rogo if not explicitly provided with -I
    #
    if [[ -z $INFO_ROGO_TOOL ]]; then
        INFO_ROGO_TOOL=$(type -P info_rogo)
        if [[ -z $CAP_Z_FLAG ]]; then
            if [[ -x ./info_rogo ]]; then
                INFO_ROGO_TOOL="./info_rogo"
            elif [[ -x ./info_rogo.sh ]]; then
                INFO_ROGO_TOOL="./info_rogo.sh"
            fi
        fi
    fi

    # verify that the info_rogo tool is executable
    #
    if [[ ! -e $INFO_ROGO_TOOL ]]; then
        echo "$0: Warning: (-I) info_rogo does not exist: $INFO_ROGO_TOOL" 1>&2
        return 1
    fi
    if [[ ! -f $INFO_ROGO_TOOL ]]; then
        echo "$0: Warning: (-I) info_rogo is not a regular file: $INFO_ROGO_TOOL" 1>&2
        return 1
    fi
    if [[ ! -x $INFO_ROGO_TOOL ]]; then
        echo "$0: Warning: (-I) info_rogo is not an executable file: $INFO_ROGO_TOOL" 1>&2
        return 1
    fi

    # found everything
    #
    return 0
}


# usage
#
export USAGE="usage: $0
        [-h] [-v level] [-V] [-n] [-N]
        [-D base_rgmdir] [-f rogue] [-I info_rogo] [-Z]
        ID_or_RANGE [ID_or_RANGE ...]

    -h          print help message and exit
    -v level    set verbosity level (def level: $V_FLAG)
    -V          print version string and exit
    -n          go thru the actions, but do not update any files (def: do the action)
    -N          do not process anything, just parse arguments (def: process something)

    -D base_rgmdir      base dir under which rogo.ID sub-dirs will be used (def: $BASE_RGMDIR)
    -f rogue            path to rogue, passed to info_rogo (def: let info_rogo search)
    -I info_rogo        path to the info_rogo tool (def: search . then \$PATH)
    -Z                  search for info_rogo only along \$PATH (def: try in . first)

    ID_or_RANGE ...     print info for sub-directories under base_rgmdir/rogo.ID
                             NOTE: ID_or_RANGE may be an integer >= 0, or a non-negative integer range (example: 0-7)

Exit codes:
     0         all OK
     2         -h and help string printed or -V and version string printed
     3         command line error
     4         base_rgmdir, or computed rogomatic directory is not a valid directory
     5         missing or non-executable info_rogo tool
     7         one or more info_rogo invocations failed
 >= 10         internal error

$NAME version: $VERSION"


# parse command line
#
while getopts :hv:VnND:f:I:Z flag; do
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
    f) ROGUE_TOOL="$OPTARG"
        ;;
    I) INFO_ROGO_TOOL="$OPTARG"
        ;;
    Z) CAP_Z_FLAG="-Z"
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


# verify the base rogomatic directory
#
if [[ ! -e $BASE_RGMDIR ]]; then
    echo "$0: ERROR: non-existent base rogomatic directory path: $BASE_RGMDIR" 1>&2
    exit 4
fi
if [[ ! -d $BASE_RGMDIR ]]; then
    echo "$0: ERROR: not a directory: $BASE_RGMDIR" 1>&2
    exit 4
fi


# find info_rogo
#
if ! find_progs; then
    echo "$0: ERROR: find_progs failed" 1>&2
    exit 5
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
    echo "$0: debug[3]: CAP_Z_FLAG=$CAP_Z_FLAG" 1>&2
    echo "$0: debug[3]: ROGUE_TOOL=$ROGUE_TOOL" 1>&2
    echo "$0: debug[3]: INFO_ROGO_TOOL=$INFO_ROGO_TOOL" 1>&2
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


# build common info_rogo options
#
unset INFO_OPTION
declare -ag INFO_OPTION
if [[ $V_FLAG -ne 0 ]]; then
    INFO_OPTION+=("-v" "$V_FLAG")
fi
if [[ -n $NOOP ]]; then
    INFO_OPTION+=("-n")
fi
if [[ -n $ROGUE_TOOL ]]; then
    INFO_OPTION+=("-f" "$ROGUE_TOOL")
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

        # verify the rogomatic directory for this ID is a directory
        #
        if [[ ! -d $RGMDIR ]]; then
            echo "$0: Warning: skipping ID: $ID - not a directory: $RGMDIR" 1>&2
            EXIT_CODE="4"   # delayed: exit 4
            continue
        fi

        # print header and call info_rogo for this ID
        #
        echo "=== ID $ID ($RGMDIR) ==="
        if [[ $V_FLAG -ge 1 ]]; then
            echo "$0: debug[1]: about to execute: $INFO_ROGO_TOOL ${INFO_OPTION[*]} -D $RGMDIR" 1>&2
        fi
        status=0
        "$INFO_ROGO_TOOL" "${INFO_OPTION[@]}" -D "$RGMDIR" || status="$?"
        if [[ $status -ne 0 ]]; then
            echo "$0: Warning: for ID: $ID - $INFO_ROGO_TOOL ${INFO_OPTION[*]} -D $RGMDIR failed, error: $status" 1>&2
            EXIT_CODE="7"   # delayed: exit 7
            continue
        fi
    done
done


# All Done!!! -- Jessica Noll, Age 2
#
if [[ $V_FLAG -ge 1 ]]; then
    echo "$0: debug[1]: about to exit: $EXIT_CODE" 1>&2
fi
exit "$EXIT_CODE"
