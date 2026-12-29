#!/usr/bin/env bash
#
# rerun_rogo.sh - run rogomatic over and over again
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
export VERSION="2.0.1 2026-12-29"
NAME=$(basename "$0")
export NAME
#
export V_FLAG=0
export SECS=""
#
export NOOP=
export DO_NOT_PROCESS=
#
export IDLE_SEC="20"
export GOODGAME=20
export USLEEP=14000
export CAP_H_FLAG=
export CAP_G_FLAG=
export CAP_U_FLAG=
export D_FLAG=
export E_FLAG=
export CAP_Z_FLAG=
export S_FLAG=
export QUIET_MODE=
export CRASH_BASE_DIR=


# NOTE: The following RGMDIR is NOT the default for rogomatic (/var/tmp/rogomatic)
#       This means you can run rogue(6) and rogomatic by hand
#       while a rogomatic rerun loop is running without interference.
#
export RGMDIR="/var/tmp/rogo"
export PLAYER_LOCK="$RGMDIR/player.lck"
export STOP_FILE="$RGMDIR/.stopfile"


# determine OS type via uname -s
#
OS_TYPE=$(uname -s)
export OS_TYPE


# setup_run - find executables, and set run_rogo command line options
#
# We search the local directory, nearby directory in case of rogue,
# and along the $PATH.  We do this in case we are building in the source
# code directory and don't want to crash a long running rerun_rogo run.
#
# usage:
#       setup_run
#
# returns:
#       0 ==> all is OK
#       1 ==> some tool was not found
#
function setup_run
{
    # find run_rogo
    #
    if [[ -z $RUN_ROGO_TOOL ]]; then
        RUN_ROGO_TOOL=$(type -P run_rogo)
        if [[ -z $CAP_Z_FLAG ]]; then
            if [[ -x ./run_rogo ]]; then
                RUN_ROGO_TOOL="./run_rogo"
            elif [[ -x ./run_rogo.sh ]]; then
                RUN_ROGO_TOOL="./run_rogo.sh"
            fi
        fi
    fi

    # verify that the run_rogo tool is executable
    #
    if [[ ! -e $RUN_ROGO_TOOL ]]; then
        echo  "$0: Warning: (-R) run_rogo does not exist: $RUN_ROGO_TOOL" 1>&2
        return 1
    fi
    if [[ ! -f $RUN_ROGO_TOOL ]]; then
        echo  "$0: Warning: (-R) run_rogo is not a regular file: $RUN_ROGO_TOOL" 1>&2
        return 1
    fi
    if [[ ! -x $RUN_ROGO_TOOL ]]; then
        echo  "$0: Warning: (-R) run_rogo is not an executable file: $RUN_ROGO_TOOL" 1>&2
        return 1
    fi

    # find rogomatic
    #
    if [[ -z $ROGOMATIC_TOOL ]]; then
        ROGOMATIC_TOOL=$(type -P rogomatic)
        if [[ -z $CAP_Z_FLAG ]]; then
            if [[ -x ./rogomatic ]]; then
                ROGOMATIC_TOOL="./rogomatic"
            fi
        fi
    fi

    # verify that the rogomatic tool is executable
    #
    if [[ ! -e $ROGOMATIC_TOOL ]]; then
        echo "$0: Warning: (-r) rogomatic does not exist: $ROGOMATIC_TOOL" 1>&2
        return 1
    fi
    if [[ ! -f $ROGOMATIC_TOOL ]]; then
        echo "$0: Warning: (-r) rogomatic is not a regular file: $ROGOMATIC_TOOL" 1>&2
        return 1
    fi
    if [[ ! -x $ROGOMATIC_TOOL ]]; then
        echo "$0: Warning: (-r) rogomatic is not an executable file: $ROGOMATIC_TOOL" 1>&2
        return 1
    fi

    # find player
    #
    if [[ -z $PLAYER_TOOL ]]; then
        PLAYER_TOOL=$(type -P player)
        if [[ -z $CAP_Z_FLAG ]]; then
            if [[ -x ./player ]]; then
                PLAYER_TOOL="./player"
            fi
        fi
    fi

    # verify that the player tool is executable
    #
    if [[ ! -e $PLAYER_TOOL ]]; then
        echo "$0: Warning: (-P) player does not exist: $PLAYER_TOOL" 1>&2
        return 1
    fi
    if [[ ! -f $PLAYER_TOOL ]]; then
        echo "$0: Warning: (-P) player is not a regular file: $PLAYER_TOOL" 1>&2
        return 1
    fi
    if [[ ! -x $PLAYER_TOOL ]]; then
        echo "$0: Warning: (-P) player is not an executable file: $PLAYER_TOOL" 1>&2
        return 1
    fi

    # find rogue
    #
    if [[ -z $ROGUE_TOOL ]]; then
        ROGUE_TOOL=$(type -P rogue)
        if [[ -z $CAP_Z_FLAG ]]; then
            if [[ -x ../rogue5.4/rogue ]]; then
                ROGUE_TOOL="../rogue5.4/rogue"
            elif [[ -x ./rogue ]]; then
                ROGUE_TOOL="./rogue"
            fi
        fi
    fi

    # verify that the rogue tool is executable
    #
    if [[ ! -e $ROGUE_TOOL ]]; then
        echo "$0: Warning: (-f) rogue does not exist: $ROGUE_TOOL" 1>&2
        return 1
    fi
    if [[ ! -f $ROGUE_TOOL ]]; then
        echo "$0: Warning: (-f) rogue is not a regular file: $ROGUE_TOOL" 1>&2
        return 1
    fi
    if [[ ! -x $ROGUE_TOOL ]]; then
        echo "$0: Warning: (-f) rogue is not an executable file: $ROGUE_TOOL" 1>&2
        return 1
    fi

    # build the run_rogo command line options
    #
    unset OPTION
    declare -ag OPTION
    if [[ -n $CAP_H_FLAG || $USLEEP -le 0 ]]; then
        OPTION+=("-H")  # no half time show
    fi
    if [[ -n $CAP_U_FLAG ]]; then
        OPTION+=("-U")          # usec delay (or none)
        OPTION+=("$USLEEP")
    fi
    OPTION+=("-P")              # set player path
    OPTION+=("$PLAYER_TOOL")
    OPTION+=("-f")              # set rogue path
    OPTION+=("$ROGUE_TOOL")
    OPTION+=("-D")              # set rogomatic directory path
    OPTION+=("$RGMDIR")
    if [[ -n $CAP_G_FLAG ]]; then
        OPTION+=("-G")          # set good game level
        OPTION+=("$GOODGAME")
    fi
    if [[ -n $SECS ]]; then
        OPTION+=("-a")          # set sleep time between actions
        OPTION+=("$SECS")
    fi
    if [[ -n $SEED ]]; then
        OPTION+=("-S")          # set seed for pseudo-random number generator
        OPTION+=("$SEED")
    fi
    if [[ -n $D_FLAG ]]; then
        OPTION+=("-d")          # use a UTC date and time sub-directory under rogomatic directory path
    fi
    if [[ -n $E_FLAG ]]; then
        OPTION+=("-e")          # turn OFF rogomatic game logging
    fi
    if [[ -n $CAP_Z_FLAG ]]; then
        OPTION+=("-Z")          # search for rogomatic, player, rogue only along $PATH
    fi
    if [[ -n $QUIET_MODE ]]; then
        OPTION+=("-q")          # turn on quiet mode
    fi
    if [[ -n $CRASH_BASE_DIR ]]; then
        OPTION+=("-C")          # set collect generated cores directory
        OPTION+=("$CRASH_BASE_DIR")
    fi

    # report locations of debug is high enough
    #
    if [[ $V_FLAG -ge 3 ]]; then
        echo "$0: debug[3]: RUN_ROGO_TOOL=$RUN_ROGO_TOOL" 1>&2
        echo "$0: debug[3]: ROGOMATIC_TOOL=$ROGOMATIC_TOOL" 1>&2
        echo "$0: debug[3]: PLAYER_TOOL=$PLAYER_TOOL" 1>&2
        echo "$0: debug[3]: ROGUE_TOOL=$ROGUE_TOOL" 1>&2
        for index in "${!OPTION[@]}"; do
            echo "$0: debug[3]: OPTION[$index]=${OPTION[$index]}" 1>&2
        done
        echo "$0: debug[3]: end of setup_run" 1>&2
        echo 1>&2
    fi

    # found everything
    #
    return 0
}


# usage
#
export USAGE="usage: $0
        [-h] [-v level] [-V] [-n] [-N]
        [-i idlesec] [-R run_rogo] [-s stopfile]
        [-a secs] [-C coredir] [-d] [-D rgmdir] [-e] [-f rogue] [-G goodlvl] [-H]
        [-P player] [-q] [-r rogomatic] [-S seed] [-U usec] [-Z]

    -h          print help message and exit
    -v level    set verbosity level (def level: $V_FLAG)
    -V          print version string and exit
    -n          go thru the actions, but do not update any files (def: do the action)
    -N          do not process anything, just parse arguments (def: process something)

    -i idlesec          sleep idlesec seconds when executables not found, or run_rogo fails (def: $IDLE_SEC)
                            NOTE: idlesec must be > 0
    -R run_rogo         path to the run_rogo tool (def: $RUN_ROGO_TOOL)
    -s stopfile         stop the rerun cycle if stopfile exists (def: $STOP_FILE)

    -a secs             set the timeout timer to secs seconds (def: no timeout timer)
    -C coredir          move core dumps under coredir, @ ==> use rgmdir/coredump (def: don't save core dumps)
                            NOTE: To improve the ability to debug core dumps using lldb(1), compile
                                  rogomatic, and player using: make clobber clang
    -d                  use a UTC date and time sub-directory under rogomatic directory path (def: don't)
    -D rgmdir           rogomatic directory (def: $RGMDIR)
                            NOTE: This implies: -s rgmdir/.stopfile
    -e                  turn off rogomatic game logging (def: rogomatic game log is $RGMDIR/gamelog)
    -f rogue            path to rogue (def: $ROGUE_TOOL)
    -G goodlvl          set the good game level to goodlvl (def: $GOODGAME)
    -H                  disable the so-called rogomatic halftime show (def: show it)

    -P player           path to player (def: $PLAYER_TOOL)
    -q                  quiet mode: do not output rogue game play (def: do)
                            NOTE: run_rogo stdout & stderr appended to rgmdir/run_rogo.log
    -r rogomatic        path to rogomatic (def: $ROGOMATIC_TOOL)
    -S seed             set rogomatic seed (def: use a random seed)
    -U usec             set the sleep time between actions to usec microseconds (def: $USLEEP)
                            NOTE: 0 ==> no delay, and implies -H
    -Z                  search for run_rogo, rogomatic, player, rogue only along \$PATH (def: try in . first)

Exit codes:
     0         all OK
     1         player already running
     2         -h and help string printed or -V and version string printed
     3         command line error
     6         problems found with or in the rogomatic directory
 >= 10         internal error

$NAME version: $VERSION"


# parse command line
#
while getopts :hv:VnNi:R:s:a:C:dD:ef:G:HP:qr:S:U:Z flag; do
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

    i) IDLE_SEC="$OPTARG"
        ;;
    R) RUN_ROGO_TOOL="$OPTARG"
        ;;
    s) STOP_FILE="$OPTARG"
        S_FLAG="-s"
        ;;

    a) SECS="$OPTARG"
        ;;
    C) CRASH_BASE_DIR="$OPTARG"
        ;;
    d) D_FLAG="-d"
        ;;
    D) RGMDIR="$OPTARG"
        PLAYER_LOCK="$RGMDIR/player.lck"
        if [[ -z $S_FLAG ]]; then
           STOP_FILE="$RGMDIR/.stopfile"
        fi
        ;;
    e) E_FLAG="-e"
        ;;
    f) ROGUE_TOOL="$OPTARG"
        ;;
    G) GOODGAME="$OPTARG"
        CAP_G_FLAG="-G"
        ;;
    H) CAP_H_FLAG="-H"
        ;;

    P) PLAYER_TOOL="$OPTARG"
        ;;
    q) QUIET_MODE="-q"
        ;;
    r) ROGOMATIC_TOOL="$OPTARG"
        ;;
    S) SEED="$OPTARG"
        ;;
    U) USLEEP="$OPTARG"
        CAP_U_FLAG="-U"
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
if [[ $V_FLAG -ge 1 ]]; then
    echo "$0: debug[1]: debug level: $V_FLAG" 1>&2
fi
if [[ $USLEEP -lt 0 ]]; then
    echo "$0: ERROR: -U $USLEEP must be >= 0" 1>&2
    echo "$USAGE" 1>&2
    exit 3
fi
if [[ $IDLE_SEC -le 0 ]]; then
    echo "$0: ERROR: -i $IDLE_SEC must be > 0" 1>&2
    echo "$USAGE" 1>&2
    exit 3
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


# find the programs
#
# NOTE: This will reset the locations that were established before
#       the command line was parsed by getopts.
#
setup_run
status="$?"
while [[ $status -ne 0 ]]; do
    echo "$0: notice: waiting $IDLE_SEC seconds for the required tools to be found" 1>&2
    sleep "$IDLE_SEC"
    setup_run
    status="$?"
done


# verify the rogomatic directory
#
if [[ ! -d $RGMDIR ]]; then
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


# print running info if verbose
#
# If -v 3 or higher, print exported variables in order that they were exported.
#
if [[ $V_FLAG -ge 3 ]]; then
    echo "$0: debug[3]: VERSION=$VERSION" 1>&2
    echo "$0: debug[3]: NAME=$NAME" 1>&2
    echo "$0: debug[3]: V_FLAG=$V_FLAG" 1>&2
    echo "$0: debug[3]: SECS=$SECS" 1>&2
    echo "$0: debug[3]: NOOP=$NOOP" 1>&2
    echo "$0: debug[3]: DO_NOT_PROCESS=$DO_NOT_PROCESS" 1>&2
    echo "$0: debug[3]: IDLE_SEC=$IDLE_SEC" 1>&2
    echo "$0: debug[3]: GOODGAME=$GOODGAME" 1>&2
    echo "$0: debug[3]: USLEEP=$USLEEP" 1>&2
    echo "$0: debug[3]: CAP_H_FLAG=$CAP_H_FLAG" 1>&2
    echo "$0: debug[3]: CAP_G_FLAG=$CAP_G_FLAG" 1>&2
    echo "$0: debug[3]: CAP_U_FLAG=$CAP_U_FLAG" 1>&2
    echo "$0: debug[3]: D_FLAG=$D_FLAG" 1>&2
    echo "$0: debug[3]: E_FLAG=$E_FLAG" 1>&2
    echo "$0: debug[3]: CAP_Z_FLAG=$CAP_Z_FLAG" 1>&2
    echo "$0: debug[3]: S_FLAG=$S_FLAG" 1>&2
    echo "$0: debug[3]: QUIET_MODE=$QUIET_MODE" 1>&2
    echo "$0: debug[3]: CRASH_BASE_DIR=$CRASH_BASE_DIR" 1>&2
    echo "$0: debug[3]: RGMDIR=$RGMDIR" 1>&2
    echo "$0: debug[3]: PLAYER_LOCK=$PLAYER_LOCK" 1>&2
    echo "$0: debug[3]: STOP_FILE=$STOP_FILE" 1>&2
    echo "$0: debug[3]: OS_TYPE=$OS_TYPE" 1>&2
fi


# verify that player isn't already running
#
# NOTE: While there is a race condition between the player tool locking the
#       player lock file, and the use of `flock(1)` below, this race condition
#       is OK: We do NOT need perfection in the test below, just a chance
#       for an early exit if it is obvious that player lock file is locked.
#
FLOCK_OPTS=("-n")
if flock -n -o /dev/null true 2>/dev/null; then
    FLOCK_OPTS+=("-o")
fi
if flock -n -E 1 /dev/null true 2>/dev/null; then
    FLOCK_OPTS+=("-E" "1")
fi
status=0
flock "${FLOCK_OPTS[@]}" "$PLAYER_LOCK" true || status="$?"
if [[ $status -eq 1 ]]; then
    echo "$0: ERROR: player appears to be running, file is locked: $PLAYER_LOCK" 1>&2
    exit 1
elif [[ $status -ne 0 ]]; then
    echo "$0: ERROR: flock ${FLOCK_OPTS[*]} $PLAYER_LOCK failed, error: $status" 1>&2
    exit 10
fi


# -N stops early before any processing is performed
#
if [[ -n $DO_NOT_PROCESS ]]; then
    if [[ $V_FLAG -ge 3 ]]; then
        echo "$0: debug[3]: arguments parsed, -N given, exiting 0" 1>&2
    fi
    exit 0
fi


# setup for process cycling
#
rc=0
if [[ -z $QUIET_MODE ]]; then
    trap 'rc=$?; tput reset; reset; exit "$rc"' 0
    trap 'exit 129' 1
    trap 'exit 130' 2
    trap 'exit 131' 3
    trap 'exit 143' 15
else
    trap 'exit 129' 1
    trap 'exit 130' 2
    trap 'exit 131' 3
    trap 'exit 143' 15
fi
if [[ -e $STOP_FILE ]]; then
    if [[ $V_FLAG -ge 1 ]]; then
        echo "$0: debug[1]: rm -f $STOP_FILE" 1>&2
    fi
    rm -f "$STOP_FILE"
    if [[ -e $STOP_FILE ]]; then
        echo "$0: ERROR: unable to pre-remove stopfile: $STOP_FILE" 1>&2
        exit 11
    fi
fi


# run the run_rogo tool in a loop
#
while :; do

    # if we find a stopfile, remove the stopfile, and exit the loop
    #
    if [[ -e $STOP_FILE ]]; then
        if [[ $V_FLAG -ge 1 ]]; then
            echo "$0: debug[1]: stopfile detected, exiting: $STOP_FILE" 1>&2
        fi
        rm -f "$STOP_FILE"
        break
    fi

    # search again for executables
    #
    setup_run
    status="$?"
    if [[ $status -ne 0 ]]; then
        sleep "$IDLE_SEC"
        continue
    fi

    # run_rogo tool
    #
    if [[ -z $NOOP ]]; then

        # case: -q quiet mode, append run_rogo output to $RGMDIR/run_rogo.log
        #
        if [[ -n $QUIET_MODE ]]; then
            if [[ $V_FLAG -ge 1 ]]; then
                echo "$0: debug[1]: about to execute: $RUN_ROGO_TOOL ${OPTION[*]} >> $RGMDIR/run_rogo.log 2>&1" 1>&2
            fi
            "$RUN_ROGO_TOOL" "${OPTION[@]}" >> "$RGMDIR/run_rogo.log" 2>&1
            status="$?"
            if [[ $status -ne 0 ]]; then
                if [[ $status -eq 129 ]]; then
                    echo "$0: notice SIGHUP: $RUN_ROGO_TOOL ${OPTION[*]} >> $RGMDIR/run_rogo.log 2>&1" 1>&2
                elif [[ $status -eq 7 ]]; then
                    echo "$0: notice: run_rogo has an exit 7: $RUN_ROGO_TOOL ${OPTION[*]} >> $RGMDIR/run_rogo.log 2>&1" 1>&2
                else
                    echo "$0: Warning: $RUN_ROGO_TOOL ${OPTION[*]} >> $RGMDIR/run_rogo.log 2>&1 failed," \
                         "error code: $status" 1>&2
                fi
            fi

        # case: normal (non quiet) mode
        #
        else
            if [[ $V_FLAG -ge 1 ]]; then
                echo "$0: debug[1]: about to execute: $RUN_ROGO_TOOL ${OPTION[*]}" 1>&2
            fi
            "$RUN_ROGO_TOOL" "${OPTION[@]}"
            status="$?"
            if [[ $status -ne 0 ]]; then
                if [[ $status -eq 129 ]]; then
                    echo "$0: notice SIGHUP: $RUN_ROGO_TOOL ${OPTION[*]}" 1>&2
                elif [[ $status -eq 7 ]]; then
                    echo "$0: notice: run_rogo has an exit 7: $RUN_ROGO_TOOL ${OPTION[*]}" 1>&2
                else
                    echo "$0: Warning: $RUN_ROGO_TOOL ${OPTION[*]} failed," \
                         "error code: $status" 1>&2
                fi
            fi
        fi
    elif [[ $V_FLAG -ge 3 ]]; then
        echo "$0: debug[3]: because of -n, execution of $RUN_ROGO_TOOL ${OPTION[*]} was disabled" 1>&2
        sleep "$IDLE_SEC"
    fi
done


# All Done!!! -- Jessica Noll, Age 2
#
exit 0
