#!/usr/bin/env bash
#
# mrerun_rogo.sh - run multiple parallel rogomatic over and over again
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
export VERSION="2.0.3 2026-12-29"
NAME=$(basename "$0")
export NAME
#
export SCRIPT_PID="$$"
#
export V_FLAG=0
export SECS=""
#
export NOOP=
export DO_NOT_PROCESS=
#
export EXIT_CODE="0"
#
# This next setting is just for the usage message
RERUN_ROGO_TOOL=$(type -P rerun_rogo)
if [[ -x ./rerun_rogo ]]; then
    RERUN_ROGO_TOOL="./rerun_rogo"
elif [[ -x ./rerun_rogo.sh ]]; then
    RERUN_ROGO_TOOL="./rerun_rogo.sh"
fi
export RERUN_ROGO_TOOL
#
# This next setting is just for the usage message
RUN_ROGO_TOOL=$(type -P run_rogo)
if [[ -x ./run_rogo ]]; then
    RUN_ROGO_TOOL="./run_rogo"
elif [[ -x ./run_rogo.sh ]]; then
    RUN_ROGO_TOOL="./run_rogo.sh"
fi
export RUN_ROGO_TOOL
#
# This next setting is just for the usage message
ROGOMATIC_TOOL=$(type -P rogomatic)
if [[ -x ./rogomatic ]]; then
    ROGOMATIC_TOOL="./rogomatic"
fi
export ROGOMATIC_TOOL
#
# This next setting is just for the usage message
PLAYER_TOOL=$(type -P player)
if [[ -x ./player ]]; then
    PLAYER_TOOL="./player"
fi
export PLAYER_TOOL
#
# This next setting is just for the usage message
ROGUE_TOOL=$(type -P rogue)
if [[ -x ../rogue5.4/rogue ]]; then
    ROGUE_TOOL="../rogue5.4/rogue"
elif [[ -x ./rogue ]]; then
    ROGUE_TOOL="./rogue"
fi
export ROGUE_TOOL
#
# This next setting is just for the usage message
UNSTUCK_PLAYER_TOOL=$(type -P unstuck_player)
if [[ -x ./unstuck_player ]]; then
    UNSTUCK_PLAYER_TOOL="./unstuck_player"
elif [[ -x ./unstuck_player.sh ]]; then
    UNSTUCK_PLAYER_TOOL="./unstuck_player.sh"
fi
export UNSTUCK_PLAYER_TOOL
#
export GOODGAME=20
export USLEEP=14000
export CAP_H_FLAG=
export CAP_G_FLAG=
export CAP_U_FLAG=
export D_FLAG=
export E_FLAG=
export CAP_Z_FLAG=
export QUIET_MODE=
export CRASH_BASE_DIR=
export TERM_TYPE=
export XTERM_TOOL=
export ITERM2_APP=
export TERMINAL_APP=
export WORK_DIR="$PWD"
export SELF_CMD="$0"


# NOTE: The following BASE_RGMDIR is NOT the default for rogomatic (/var/tmp/rogomatic)
#       This means you can run rogue(6) and rogomatic by hand
#       while a rogomatic rerun loop is running without interference.
#
export BASE_RGMDIR="/var/tmp/mrogo"
export S_FLAG=
export STOP_FILE=


# determine OS type via uname -s
#
OS_TYPE=$(uname -s)
export OS_TYPE


# find_progs - find executables
#
# We search the local directory, nearby directory in case of rogue,
# and along the $PATH.  We do this in case we are building in the source
# code directory and don't want to crash a long running rerun_rogo run.
#
# usage:
#       find_progs
#
# returns:
#       0 ==> all is OK
#       1 ==> some warning was issued
#
function find_progs
{
    # verify that the rerun_rogo tool is executable
    #
    if [[ ! -e $RERUN_ROGO_TOOL ]]; then
        echo "$0: Warning: rerun_rogo does not exist: $RERUN_ROGO_TOOL" 1>&2
        return 1
    fi
    if [[ ! -f $RERUN_ROGO_TOOL ]]; then
        echo "$0: Warning: rerun_rogo is not a regular file: $RERUN_ROGO_TOOL" 1>&2
        return 1
    fi
    if [[ ! -x $RERUN_ROGO_TOOL ]]; then
        echo "$0: Warning: rerun_rogo is not an executable file: $RERUN_ROGO_TOOL" 1>&2
        return 1
    fi

    # verify that the run_rogo tool is executable
    #
    if [[ ! -e $RUN_ROGO_TOOL ]]; then
        echo "$0: Warning: run_rogo does not exist: $RUN_ROGO_TOOL" 1>&2
        return 1
    fi
    if [[ ! -f $RUN_ROGO_TOOL ]]; then
        echo "$0: Warning: run_rogo is not a regular file: $RUN_ROGO_TOOL" 1>&2
        return 1
    fi
    if [[ ! -x $RUN_ROGO_TOOL ]]; then
        echo "$0: Warning: run_rogo is not an executable file: $RUN_ROGO_TOOL" 1>&2
        return 1
    fi

    # verify that the rogomatic tool is executable
    #
    if [[ ! -e $ROGOMATIC_TOOL ]]; then
        echo "$0: Warning: rogomatic does not exist: $ROGOMATIC_TOOL" 1>&2
        return 1
    fi
    if [[ ! -f $ROGOMATIC_TOOL ]]; then
        echo "$0: Warning: rogomatic is not a regular file: $ROGOMATIC_TOOL" 1>&2
        return 1
    fi
    if [[ ! -x $ROGOMATIC_TOOL ]]; then
        echo "$0: Warning: rogomatic is not an executable file: $ROGOMATIC_TOOL" 1>&2
        return 1
    fi

    # verify that the player tool is executable
    #
    if [[ ! -e $PLAYER_TOOL ]]; then
        echo "$0: Warning: player does not exist: $PLAYER_TOOL" 1>&2
        return 1
    fi
    if [[ ! -f $PLAYER_TOOL ]]; then
        echo "$0: Warning: player is not a regular file: $PLAYER_TOOL" 1>&2
        return 1
    fi
    if [[ ! -x $PLAYER_TOOL ]]; then
        echo "$0: Warning: player is not an executable file: $PLAYER_TOOL" 1>&2
        return 1
    fi

    # verify that the rogue tool is executable
    #
    if [[ ! -e $ROGUE_TOOL ]]; then
        echo "$0: Warning: rogue does not exist: $ROGUE_TOOL" 1>&2
        return 1
    fi
    if [[ ! -f $ROGUE_TOOL ]]; then
        echo "$0: Warning: rogue is not a regular file: $ROGUE_TOOL" 1>&2
        return 1
    fi
    if [[ ! -x $ROGUE_TOOL ]]; then
        echo "$0: Warning: rogue is not an executable file: $ROGUE_TOOL" 1>&2
        return 1
    fi

    # verify that the unstuck_player tool is executable
    #
    if [[ ! -e $UNSTUCK_PLAYER_TOOL ]]; then
        echo "$0: Warning: unstuck_player does not exist: $UNSTUCK_PLAYER_TOOL" 1>&2
        return 1
    fi
    if [[ ! -f $UNSTUCK_PLAYER_TOOL ]]; then
        echo "$0: Warning: unstuck_player is not a regular file: $UNSTUCK_PLAYER_TOOL" 1>&2
        return 1
    fi
    if [[ ! -x $UNSTUCK_PLAYER_TOOL ]]; then
        echo "$0: Warning: unstuck_player is not an executable file: $UNSTUCK_PLAYER_TOOL" 1>&2
        return 1
    fi

    # found everything
    #
    return 0
}


# build_forward_opts - build command line options to pass to a single-ID child invocation
#
# Collects all active options except -W so spawned terminal windows or background jobs
# run a single ID in foreground mode with the same settings.
#
function build_forward_opts
{
    unset FORWARD_OPTS
    declare -ag FORWARD_OPTS
    if [[ $V_FLAG -ne 0 ]]; then
        FORWARD_OPTS+=("-v" "$V_FLAG")
    fi
    if [[ -n $NOOP ]]; then
        FORWARD_OPTS+=("-n")
    fi
    if [[ -n $DO_NOT_PROCESS ]]; then
        FORWARD_OPTS+=("-N")
    fi
    FORWARD_OPTS+=("-o" "$UNSTUCK_PLAYER_TOOL")
    FORWARD_OPTS+=("-O" "$RERUN_ROGO_TOOL")
    FORWARD_OPTS+=("-R" "$RUN_ROGO_TOOL")
    if [[ -n $S_FLAG && -n $STOP_FILE ]]; then
        FORWARD_OPTS+=("-s" "$STOP_FILE")
    fi
    if [[ -n $SECS ]]; then
        FORWARD_OPTS+=("-a" "$SECS")
    fi
    if [[ -n $CRASH_BASE_DIR ]]; then
        FORWARD_OPTS+=("-C" "$CRASH_BASE_DIR")
    fi
    if [[ -n $D_FLAG ]]; then
        FORWARD_OPTS+=("-d")
    fi
    FORWARD_OPTS+=("-D" "$BASE_RGMDIR")
    if [[ -n $E_FLAG ]]; then
        FORWARD_OPTS+=("-e")
    fi
    FORWARD_OPTS+=("-f" "$ROGUE_TOOL")
    if [[ -n $CAP_G_FLAG ]]; then
        FORWARD_OPTS+=("-G" "$GOODGAME")
    fi
    if [[ -n $CAP_H_FLAG ]]; then
        FORWARD_OPTS+=("-H")
    fi
    FORWARD_OPTS+=("-P" "$PLAYER_TOOL")
    if [[ -n $QUIET_MODE ]]; then
        FORWARD_OPTS+=("-q")
    fi
    FORWARD_OPTS+=("-r" "$ROGOMATIC_TOOL")
    if [[ -n $SEED ]]; then
        FORWARD_OPTS+=("-S" "$SEED")
    fi
    if [[ -n $CAP_U_FLAG ]]; then
        FORWARD_OPTS+=("-U" "$USLEEP")
    fi
    if [[ -n $CAP_Z_FLAG ]]; then
        FORWARD_OPTS+=("-Z")
    fi
}


# setup_iterm2_profile - ensure the Rogomatic-7pt Dynamic Profile exists for iTerm2
#
function setup_iterm2_profile
{
    local dynamic_dir="$HOME/Library/Application Support/iTerm2/DynamicProfiles"
    local profile_json="$dynamic_dir/rogomatic-7pt.json"

    if [[ ! -d $dynamic_dir ]]; then
        mkdir -p "$dynamic_dir" || return 1
    fi
    # If any existing Dynamic Profile file already defines Rogomatic-7pt, leave it alone
    if grep -q '"Name"[[:space:]]*:[[:space:]]*"Rogomatic-7pt"' "$dynamic_dir"/*.json 2>/dev/null; then
        return 0
    fi
    # Write to a dedicated file only if it does not already exist (never overwrite user profiles)
    if [[ -e $profile_json ]]; then
        echo "$0: Warning: $profile_json already exists but does not define Rogomatic-7pt; not overwriting" 1>&2
        return 1
    fi
    if ! cat <<'EOF' > "$profile_json"; then
{
  "Profiles": [
    {
      "Name": "Rogomatic-7pt",
      "Guid": "rogomatic-7pt-guid",
      "Normal Font": "Monaco 7",
      "Columns": 81,
      "Rows": 25,
      "Close Sessions On End": true
    }
  ]
}
EOF
        return 1
    fi
    # Give iTerm2 a moment to detect the new Dynamic Profile
    sleep 1
    return 0
}


# launch_term_id - launch a single ID in the configured -W term_type
#
# usage:
#       launch_term_id ID
#
# returns:
#       0 ==> launched successfully
#       8 ==> failed to launch
#
function launch_term_id
{
    local id="$1"
    local cmd_str=""
    local arg
    local child_pid
    local child_status

    build_forward_opts
    printf -v cmd_str 'cd %q && %q' "$WORK_DIR" "$SELF_CMD"
    for arg in "${FORWARD_OPTS[@]}"; do
        printf -v cmd_str '%s %q' "$cmd_str" "$arg"
    done
    printf -v cmd_str '%s %q' "$cmd_str" "$id"

    case "$TERM_TYPE" in
        xterm)
            if [[ -z $NOOP ]]; then
                if [[ $V_FLAG -ge 1 ]]; then
                    echo "$0: debug[1]: launching xterm for ID $id: $XTERM_TOOL -geometry 81x25 -fa Monaco -fs 7 -e bash -c \"$cmd_str\"" 1>&2
                fi
                "$XTERM_TOOL" -geometry 81x25 -fa "Monaco" -fs 7 -e bash -c "$cmd_str" &
                child_pid="$!"
                sleep 0.2
                if ! kill -0 "$child_pid" 2>/dev/null; then
                    child_status=0
                    wait "$child_pid" 2>/dev/null || child_status="$?"
                    if [[ $child_status -ne 0 ]]; then
                        echo "$0: Warning: failed to launch xterm for ID: $id (error: $child_status)" 1>&2
                        return 8
                    fi
                fi
            elif [[ $V_FLAG -ge 3 ]]; then
                echo "$0: debug[3]: because of -n, did not launch xterm for ID: $id" 1>&2
            fi
            ;;

        iterm2)
            if [[ -z $NOOP ]]; then
                if [[ $V_FLAG -ge 1 ]]; then
                    echo "$0: debug[1]: launching iTerm2 for ID $id" 1>&2
                fi
                if ! osascript - "$cmd_str; exit" <<'EOF'; then
on run argv
    set launchCmd to item 1 of argv
    tell application "iTerm2"
        activate
        set w to create window with profile "Rogomatic-7pt"
        tell current session of w
            write text launchCmd
        end tell
    end tell
end run
EOF
                    echo "$0: Warning: failed to launch iTerm2 window for ID: $id" 1>&2
                    return 8
                fi
                sleep 0.2
            elif [[ $V_FLAG -ge 3 ]]; then
                echo "$0: debug[3]: because of -n, did not launch iTerm2 window for ID: $id" 1>&2
            fi
            ;;

        terminal)
            if [[ -z $NOOP ]]; then
                if [[ $V_FLAG -ge 1 ]]; then
                    echo "$0: debug[1]: launching Terminal.app for ID $id" 1>&2
                fi
                if ! osascript - "$cmd_str; exit" <<'EOF'; then
on run argv
    set launchCmd to item 1 of argv
    tell application "Terminal"
        activate
        set w to do script launchCmd
        set font name of w to "Monaco"
        set font size of w to 7
        set number of columns of w to 81
        set number of rows of w to 25
    end tell
end run
EOF
                    echo "$0: Warning: failed to launch Terminal.app window for ID: $id" 1>&2
                    return 8
                fi
                sleep 0.2
            elif [[ $V_FLAG -ge 3 ]]; then
                echo "$0: debug[3]: because of -n, did not launch Terminal.app window for ID: $id" 1>&2
            fi
            ;;

        bg)
            if [[ -z $NOOP ]]; then
                if [[ $V_FLAG -ge 1 ]]; then
                    echo "$0: debug[1]: launching in background for ID $id: $SELF_CMD ${FORWARD_OPTS[*]} $id &" 1>&2
                fi
                "$SELF_CMD" "${FORWARD_OPTS[@]}" "$id" &
                child_pid="$!"
                sleep 0.2
                if ! kill -0 "$child_pid" 2>/dev/null; then
                    child_status=0
                    wait "$child_pid" 2>/dev/null || child_status="$?"
                    if [[ $child_status -ne 0 ]]; then
                        echo "$0: Warning: failed to launch background job for ID: $id (error: $child_status)" 1>&2
                        return 8
                    fi
                fi
            elif [[ $V_FLAG -ge 3 ]]; then
                echo "$0: debug[3]: because of -n, did not launch background job for ID: $id" 1>&2
            fi
            ;;

        *)
            echo "$0: ERROR: internal error: unexpected TERM_TYPE: $TERM_TYPE" 1>&2
            return 8
            ;;
    esac
    return 0
}


# setup_id - setup for a specific numerical ID
#
# For a given numerical ID, we setup for later processing:
#
#       $RGMDIR                         # based on $ID, creating $RGMDIR if needed
#       $PLAYER_LOCK                    # based on $RGMDIR (and indirectly on $ID)
#       $STOP_FILE                      # based on $RGMDIR (and indirectly on $ID)
#       ${UNSTUCK_PLAYER_OPTION[@]}     # based on $RGMDIR (and indirectly on $ID) plus command line options
#       ${RERUN_OPTION[@]}              # based on $RGMDIR (and indirectly on $ID) plus command line options
#
# usage:
#       setup_id ID
#
# returns:
#       0 ==> successful setup for ID
#       1 ==> some warning was issued, cannot process with this ID
#
function setup_id
{
    if [[ $# -ne 1 ]]; then
        echo "$0: ERROR: setup_id expects 1 arg, found: $#" 1>&2
        exit 3
    fi
    ID="$1"

    # set the rogomatic directory
    #
    export RGMDIR="$BASE_RGMDIR/rogo.$ID"
    if [[ ! -d $RGMDIR ]]; then
        mkdir -p "$RGMDIR"
    fi
    if [[ ! -e $RGMDIR ]]; then
        echo "$0: Warning: non-existent rogomatic directory path: $RGMDIR" 1>&2
        return 1
    fi
    if [[ ! -d $RGMDIR ]]; then
        echo "$0: Warning: not a directory: $RGMDIR" 1>&2
        return 1
    fi
    if [[ ! -w $RGMDIR ]]; then
        echo "$0: Warning: not a writable directory: $RGMDIR" 1>&2
        return 1
    fi
    export PLAYER_LOCK="$RGMDIR/player.lck"

    # set the .stopfile if -s was not used
    #
    if [[ -z $S_FLAG ]]; then
        STOP_FILE="$RGMDIR/.stopfile"
    fi

    # build unstuck_player command line options
    #
    unset UNSTUCK_PLAYER_OPTION
    declare -ag UNSTUCK_PLAYER_OPTION
    UNSTUCK_PLAYER_OPTION+=("-D")               # set rogomatic directory path
    UNSTUCK_PLAYER_OPTION+=("$RGMDIR")
    UNSTUCK_PLAYER_OPTION+=("-v")               # set verbosity level
    UNSTUCK_PLAYER_OPTION+=("1")
    #
    # must be last
    #
    UNSTUCK_PLAYER_OPTION+=("--")                                   # end of options
    UNSTUCK_PLAYER_OPTION+=("$RGMDIR/unstuck.log")    # set unstuck.log path

    # build the rerun_rogo command line options
    #
    unset RERUN_OPTION
    declare -ag RERUN_OPTION
    if [[ -n $CAP_H_FLAG || $USLEEP -le 0 ]]; then
        RERUN_OPTION+=("-H")    # no half time show
    fi
    if [[ -n $CAP_U_FLAG ]]; then
        RERUN_OPTION+=("-U")            # usec delay (or none)
        RERUN_OPTION+=("$USLEEP")
    fi
    RERUN_OPTION+=("-P")                # set player path
    RERUN_OPTION+=("$PLAYER_TOOL")
    RERUN_OPTION+=("-R")                # set run_rogo path
    RERUN_OPTION+=("$RUN_ROGO_TOOL")
    RERUN_OPTION+=("-f")                # set rogue path
    RERUN_OPTION+=("$ROGUE_TOOL")
    RERUN_OPTION+=("-D")                # set rogomatic directory path
    RERUN_OPTION+=("$RGMDIR")
    RERUN_OPTION+=("-s")                # set stopfile path
    if [[ -z $S_FLAG || -z $STOP_FILE ]]; then
        RERUN_OPTION+=("$RGMDIR/.stopfile")
    elif [[ -n $STOP_FILE ]]; then
        RERUN_OPTION+=("$STOP_FILE")
    else
        echo "$0: Warning: STOP_FILE is empty and -s was used" 1>&2
        return 1
    fi
    if [[ -n $CAP_G_FLAG ]]; then
        RERUN_OPTION+=("-G")            # set good game level
        RERUN_OPTION+=("$GOODGAME")
    fi
    if [[ -n $SECS ]]; then
        RERUN_OPTION+=("-a")            # set sleep time between actions
        RERUN_OPTION+=("$SECS")
    fi
    if [[ -n $SEED ]]; then
        RERUN_OPTION+=("-S")            # set seed for pseudo-random number generator
        RERUN_OPTION+=("$SEED")
    fi
    if [[ -n $D_FLAG ]]; then
        RERUN_OPTION+=("-d")            # use a UTC date and time sub-directory under rogomatic directory path
    fi
    if [[ -n $E_FLAG ]]; then
        RERUN_OPTION+=("-e")            # turn OFF rogomatic game logging
    fi
    if [[ -n $CAP_Z_FLAG ]]; then
        RERUN_OPTION+=("-Z")            # search for rogomatic, player, rogue only along $PATH
    fi
    if [[ -n $QUIET_MODE ]]; then
        RERUN_OPTION+=("-q")            # turn on quiet mode
    fi
    if [[ -n $CRASH_BASE_DIR ]]; then
        RERUN_OPTION+=("-C")            # set collect generated cores directory
        RERUN_OPTION+=("$CRASH_BASE_DIR")
    fi

    # successful setup for ID
    #
    return 0
}


# usage
#
export USAGE="usage: $0
        [-h] [-v level] [-V] [-n] [-N]
        [-o unstuck_player] [-O rerun_rogo] [-R run_rogo] [-s stopfile]
        [-a secs] [-C coredir] [-d] [-D base_rgmdir] [-e] [-f rogue] [-G goodlvl] [-H]
        [-P player] [-q] [-r rogomatic] [-S seed] [-U usec] [-Z] [-W term_type]
        ID_or_RANGE [ID_or_RANGE ...]

    -h          print help message and exit
    -v level    set verbosity level (def level: $V_FLAG)
    -V          print version string and exit
    -n          go thru the actions, but do not update any files (def: do the action)
    -N          do not process anything, just parse arguments (def: process something)

    -o unstuck_player   path to the unstuck_player tool (def: $UNSTUCK_PLAYER_TOOL)
    -O rerun_rogo       path to the rerun_rogo tool (def: $RERUN_ROGO_TOOL)
    -R run_rogo         path to the run_rogo tool (def: $RUN_ROGO_TOOL)
    -s stopfile         stop the rerun cycle if stopfile exists (def: $BASE_RGMDIR/rogo.ID/.stopfile)

    -a secs             set the timeout timer to secs seconds (def: no timeout timer)
    -C coredir          move core dumps under coredir, @ ==> use base_rgmdir/rogo.ID/coredump (def: don't save core dumps)
                            NOTE: To improve the ability to debug core dumps using lldb(1), compile
                                  rogomatic, and player using: make clobber clang
    -d                  use a UTC date and time sub-directory under rogomatic directory path (def: don't)
    -D base_rgmdir      base rogomatic directory under which a sub-directory rogo.id will be created (def: $BASE_RGMDIR)
                            NOTE: This implies: -s $BASE_RGMDIR/rogo.ID/.stopfile
    -e                  turn off rogomatic game logging (def: rogomatic game log is $BASE_RGMDIR/rogo.ID/gamelog)
    -f rogue            path to rogue (def: $ROGUE_TOOL)
    -G goodlvl          set the good game level to goodlvl (def: $GOODGAME)
    -H                  disable the so-called rogomatic halftime show (def: show it)

    -P player           path to player (def: $PLAYER_TOOL)
    -q                  quiet mode: do not output rogue game play (def: do)
                            NOTE: rerun_rogo stdout & stderr appended to rgmdir/rogo.ID/rerun_rogo.log
                            NOTE: -W bg implies -q
    -r rogomatic        path to rogomatic (def: $ROGOMATIC_TOOL)
    -S seed             set rogomatic seed (def: use a random seed)
    -U usec             set the sleep time between actions to usec microseconds (def: $USLEEP)
                            NOTE: 0 ==> no delay, and implies -H
    -W term_type        launch within a separate terminal window (def: do not)
                            NOTE: Supported term_type are: xterm, iterm2, terminal, bg
                            NOTE: aliases for the iterm2 term_type: iTerm2, iterm2, iTerm, iterm
                            NOTE: aliases for the terminal term_type: Terminal
                            NOTE: iterm2, and terminal term_type are supported under macOS (Darwin) only
                            NOTE: bg (just run in the background) implies -q
                            NOTE: While -W bg implies -q, stdout or stderr output from multiple IDs may still overlap
    -Z                  search for run_rogo, rogomatic, player, rogue only along \$PATH (def: try in . first)

    ID_or_RANGE ...     launch under a sub-directory under base_rgmdir/rogo.ID
                             NOTE: ID_or_RANGE may be an integer >= 0, or a non-negative integer range (example: 0-7)
                             NOTE: Multiple ID_or_RANGE args are supported ONLY if -W term_type is also used

Exit codes:
     0         all OK
     1         player already running, or failed to test the lock
     2         -h and help string printed or -V and version string printed
     3         command line error
     4         base_rgmdir, or computed rogomatic directory is not a valid writable directory
     5         some internal tool is not found or not an executable file
     6         flock(1) test on player lock file failed
     7         rerun_rogo tool failed
     8         invalid -W term_type, term_type application not found, or failed to launch term_type application
 >= 10         internal error

$NAME version: $VERSION"


# parse command line
#
while getopts :hv:VnNo:O:R:s:a:C:dD:ef:G:HP:qr:S:U:W:Z flag; do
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

    o) UNSTUCK_PLAYER_TOOL="$OPTARG"
        ;;
    O) RERUN_ROGO_TOOL="$OPTARG"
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
    D) BASE_RGMDIR="$OPTARG"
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
    W) TERM_TYPE="$OPTARG"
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


# validate -W term_type if given
#
if [[ -n $TERM_TYPE ]]; then
    case "$TERM_TYPE" in
    xterm)
        XTERM_TOOL=$(type -P xterm)
        if [[ -z $XTERM_TOOL || ! -x $XTERM_TOOL ]]; then
            echo "$0: ERROR: -W xterm requested, but xterm not found in PATH" 1>&2
            exit 8
        fi
        ;;
    iTerm2|iterm2|iTerm|iterm)
        TERM_TYPE="iterm2"
        if [[ $OS_TYPE != "Darwin" ]]; then
            echo "$0: ERROR: -W iterm2 only supported under macOS" 1>&2
            echo "$USAGE" 1>&2
            exit 8
        fi
        if [[ -d /Applications/iTerm.app ]]; then
            ITERM2_APP="/Applications/iTerm.app"
        elif [[ -d /Applications/iTerm2.app ]]; then
            ITERM2_APP="/Applications/iTerm2.app"
        elif [[ -d "$HOME/Applications/iTerm.app" ]]; then
            ITERM2_APP="$HOME/Applications/iTerm.app"
        elif [[ -d "$HOME/Applications/iTerm2.app" ]]; then
            ITERM2_APP="$HOME/Applications/iTerm2.app"
        else
            echo "$0: ERROR: -W iterm2 requested, but iTerm2 application not found" 1>&2
            exit 8
        fi
        ;;
    terminal|Terminal)
        TERM_TYPE="terminal"
        if [[ $OS_TYPE != "Darwin" ]]; then
            echo "$0: ERROR: -W terminal only supported under macOS" 1>&2
            echo "$USAGE" 1>&2
            exit 8
        fi
        if [[ -d /System/Applications/Utilities/Terminal.app ]]; then
            TERMINAL_APP="/System/Applications/Utilities/Terminal.app"
        elif [[ -d /Applications/Utilities/Terminal.app ]]; then
            TERMINAL_APP="/Applications/Utilities/Terminal.app"
        else
            echo "$0: ERROR: -W terminal requested, but Terminal.app not found" 1>&2
            exit 8
        fi
        ;;
    bg)
        QUIET_MODE="-q"
        ;;
    *)
        echo "$0: ERROR: unsupported -W term_type: $TERM_TYPE" 1>&2
        echo "$USAGE" 1>&2
        exit 8
        ;;
    esac
fi


# validate ID_or_RANGE args
#
if [[ $# -gt 1 && -z $TERM_TYPE ]]; then
    echo "$0: ERROR: Use of multiple ID_or_RANGE args requires use of a -W term_type command line option" 1>&2
    echo "$USAGE" 1>&2
    exit 3
fi
for ID_RANGE in "$@"; do

    # case: ID_RANGE is of the form: ID1-ID2
    #
    if [[ $ID_RANGE =~ ^([0-9]+)-([0-9]+)$ ]]; then
        LOW_ID="${BASH_REMATCH[1]}"
        HIGH_ID="${BASH_REMATCH[2]}"

    # case: ID_RANGE is just a numeric ID
    #
    elif [[ $ID_RANGE =~ ^([0-9]+)$ ]]; then
        LOW_ID="${BASH_REMATCH[1]}"
        HIGH_ID="$LOW_ID"

    # case: invalid ID_RANGE command line arg
    #
    else
        echo "$0: ERROR: ignoring ID_or_RANGE arg: $ID_RANGE" 1>&2
        echo "$USAGE" 1>&2
        exit 3
    fi
    if [[ $LOW_ID -gt $HIGH_ID || $LOW_ID -lt 0 || $HIGH_ID -lt 0 ]]; then
        echo "$0: ERROR: invalid ID_or_RANGE range: $ID_RANGE" 1>&2
        echo "$USAGE" 1>&2
        exit 3
    fi

    # If the range is more than one ID, we must also have a -W term_type
    #
    if [[ $LOW_ID -lt $HIGH_ID && -z $TERM_TYPE ]]; then
        echo "$0: ERROR: use of a range of IDs requires use of a -W term_type command line option" 1>&2
        echo "$USAGE" 1>&2
        exit 3
    fi
done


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


# find the programs
#
# NOTE: This will reset the locations that were established before
#       the command line was parsed by getopts.
#
find_progs
status="$?"
if [[ $status -ne 0 ]]; then
    echo "$0: ERROR: find_progs failed," \
         "error code: $status" 1>&2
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
    echo "$0: debug[3]: SECS=$SECS" 1>&2
    echo "$0: debug[3]: NOOP=$NOOP" 1>&2
    echo "$0: debug[3]: DO_NOT_PROCESS=$DO_NOT_PROCESS" 1>&2
    echo "$0: debug[3]: EXIT_CODE=$EXIT_CODE" 1>&2
    echo "$0: debug[3]: RERUN_ROGO_TOOL=$RERUN_ROGO_TOOL" 1>&2
    echo "$0: debug[3]: RUN_ROGO_TOOL=$RUN_ROGO_TOOL" 1>&2
    echo "$0: debug[3]: ROGOMATIC_TOOL=$ROGOMATIC_TOOL" 1>&2
    echo "$0: debug[3]: PLAYER_TOOL=$PLAYER_TOOL" 1>&2
    echo "$0: debug[3]: ROGUE_TOOL=$ROGUE_TOOL" 1>&2
    echo "$0: debug[3]: UNSTUCK_PLAYER_TOOL=$UNSTUCK_PLAYER_TOOL" 1>&2
    echo "$0: debug[3]: GOODGAME=$GOODGAME" 1>&2
    echo "$0: debug[3]: USLEEP=$USLEEP" 1>&2
    echo "$0: debug[3]: CAP_H_FLAG=$CAP_H_FLAG" 1>&2
    echo "$0: debug[3]: CAP_G_FLAG=$CAP_G_FLAG" 1>&2
    echo "$0: debug[3]: CAP_U_FLAG=$CAP_U_FLAG" 1>&2
    echo "$0: debug[3]: D_FLAG=$D_FLAG" 1>&2
    echo "$0: debug[3]: E_FLAG=$E_FLAG" 1>&2
    echo "$0: debug[3]: CAP_Z_FLAG=$CAP_Z_FLAG" 1>&2
    echo "$0: debug[3]: QUIET_MODE=$QUIET_MODE" 1>&2
    echo "$0: debug[3]: CRASH_BASE_DIR=$CRASH_BASE_DIR" 1>&2
    echo "$0: debug[3]: TERM_TYPE=$TERM_TYPE" 1>&2
    echo "$0: debug[3]: XTERM_TOOL=$XTERM_TOOL" 1>&2
    echo "$0: debug[3]: ITERM2_APP=$ITERM2_APP" 1>&2
    echo "$0: debug[3]: TERMINAL_APP=$TERMINAL_APP" 1>&2
    echo "$0: debug[3]: WORK_DIR=$WORK_DIR" 1>&2
    echo "$0: debug[3]: BASE_RGMDIR=$BASE_RGMDIR" 1>&2
    echo "$0: debug[3]: S_FLAG=$S_FLAG" 1>&2
    echo "$0: debug[3]: STOP_FILE=$STOP_FILE" 1>&2
    echo "$0: debug[3]: OS_TYPE=$OS_TYPE" 1>&2
    echo "$0: debug[3]: PLAYER_LOCK=$PLAYER_LOCK" 1>&2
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


# determine supported flock(1) options
#
FLOCK_OPTS=("-n")
if flock -n -o /dev/null true 2>/dev/null; then
    FLOCK_OPTS+=("-o")
fi
if flock -n -E 1 /dev/null true 2>/dev/null; then
    FLOCK_OPTS+=("-E" "1")
fi


# prepare iTerm2 Dynamic Profile if -W iterm2 was requested
#
if [[ $TERM_TYPE == "iterm2" && -z $NOOP ]]; then
    setup_iterm2_profile
    status="$?"
    if [[ $status -ne 0 ]]; then
        echo "$0: ERROR: failed to configure iTerm2 Dynamic Profile" 1>&2
        exit 8
    fi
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

        # case: -W term_type was specified, launch in separate terminal/background
        #
        if [[ -n $TERM_TYPE ]]; then
            launch_term_id "$ID"
            status="$?"
            if [[ $status -ne 0 ]]; then
                EXIT_CODE="8"   # delayed: exit 8
            fi
            continue
        fi

        # setup for this ID (foreground mode, no -W)
        #
        if [[ $V_FLAG -ge 1 ]]; then
            echo "$0: debug[1]: about to process ID: $ID" 1>&2
        fi
        setup_id "$ID"
        status="$?"
        if [[ $status -ne 0 ]]; then
            echo "$0: Warning: setup_id unsuccessful for ID: $ID" 1>&2
            EXIT_CODE="4"   # delayed: exit 4
            continue
        fi
        #
        if [[ $V_FLAG -ge 1 ]]; then
            echo "$0: debug[1]: processing for ID: $ID" 1>&2
        fi
        if [[ $V_FLAG -ge 3 ]]; then
            echo "$0: debug[3]: RGMDIR=$RGMDIR" 1>&2
        fi
        if [[ $V_FLAG -ge 5 ]]; then
            for index in "${!RERUN_OPTION[@]}"; do
                echo "$0: debug[5]: RERUN_OPTION[$index]=${RERUN_OPTION[$index]}" 1>&2
            done
            for index in "${!UNSTUCK_PLAYER_OPTION[@]}"; do
                echo "$0: debug[5]: UNSTUCK_PLAYER_OPTION[$index]=${UNSTUCK_PLAYER_OPTION[$index]}" 1>&2
            done
        fi

        # verify that player isn't already running
        #
        # NOTE: While there is a race condition between the player tool locking the
        #       player lock file, and the use of `flock(1)` below, this race condition
        #       is OK: We do NOT need perfection in the test below, just a chance
        #       for an early exit if it is obvious that player lock file is locked.
        #
        status=0
        flock "${FLOCK_OPTS[@]}" "$PLAYER_LOCK" true || status="$?"
        if [[ $status -eq 1 ]]; then
            echo "$0: notice: ignoring ID: $ID as player appears to be running, file is locked: $PLAYER_LOCK" 1>&2
            continue
        elif [[ $status -ne 0 ]]; then
            echo "$0: Warning: skipping ID: $ID as flock ${FLOCK_OPTS[*]} $PLAYER_LOCK failed, error: $status" 1>&2
            EXIT_CODE="6"   # delayed: exit 6
            continue
        fi

        # report any SIGHUP received
        #
        trap 'tput reset; reset; exit 129' HUP

        # run unstuck_player tool in the background
        #
        export WATCHER_PID=
        if [[ -z $NOOP ]]; then
            (
                # run unstuck_player in the background
                #
                if [[ $V_FLAG -ge 3 ]]; then
                    echo "$0: debug[3]: about to execute: $UNSTUCK_PLAYER_TOOL ${UNSTUCK_PLAYER_OPTION[*]}" 1>&2
                fi
                exec "$UNSTUCK_PLAYER_TOOL" "${UNSTUCK_PLAYER_OPTION[@]}"
            ) &
            WATCHER_PID="$!"
            if [[ $V_FLAG -ge 3 ]]; then
                echo "$0: debug[3]: background watcher pid: $WATCHER_PID"
            fi

        elif [[ $V_FLAG -ge 3 ]]; then
            echo "$0: debug[3]: because of -n, execution of $UNSTUCK_PLAYER_TOOL ${UNSTUCK_PLAYER_OPTION[*]} was disabled" 1>&2
        fi

        # run rerun_rogo tool
        #
        if [[ -z $NOOP ]]; then

            # case: -q quiet mode, append rerun_rogo output to $RGMDIR/rerun_rogo.log
            #
            if [[ -n $QUIET_MODE ]]; then

                if [[ $V_FLAG -ge 1 ]]; then
                    echo "$0: debug[1]: about to execute: $RERUN_ROGO_TOOL ${RERUN_OPTION[*]} >> $RGMDIR/rerun_rogo.log 2>&1" 1>&2
                fi
                "$RERUN_ROGO_TOOL" "${RERUN_OPTION[@]}" >> "$RGMDIR/rerun_rogo.log" 2>&1
                RERUN_EXIT="$?"
                if [[ $RERUN_EXIT -ne 0 ]]; then
                    echo "$0: ERROR: $RERUN_ROGO_TOOL ${RERUN_OPTION[*]} >> $RGMDIR/rerun_rogo.log 2>&1 failed," \
                         "error code: $RERUN_EXIT" 1>&2
                    EXIT_CODE="7"   # delayed: exit 7
                fi

            # case: normal (non quiet) mode
            #
            else

                if [[ $V_FLAG -ge 1 ]]; then
                    echo "$0: debug[1]: about to execute: $RERUN_ROGO_TOOL ${RERUN_OPTION[*]}" 1>&2
                fi
                "$RERUN_ROGO_TOOL" "${RERUN_OPTION[@]}"
                RERUN_EXIT="$?"
                if [[ $RERUN_EXIT -ne 0 ]]; then
                    echo "$0: ERROR: $RERUN_ROGO_TOOL ${RERUN_OPTION[*]} failed," \
                         "error code: $RERUN_EXIT" 1>&2
                    EXIT_CODE="7"   # delayed: exit 7
                fi

            fi

            # cleanup trap
            #
            trap - HUP

            # terminate unstuck_player tool
            #
            if [[ -n $WATCHER_PID && $WATCHER_PID -ne $SCRIPT_PID ]]; then
                if [[ $V_FLAG -ge 3 ]]; then
                    echo "$0: debug[3]: kill -TERM $WATCHER_PID 2>/dev/null" 1>&2
                fi
                kill -TERM "$WATCHER_PID" 2>/dev/null || true
            fi
            if [[ -z $QUIET_MODE ]]; then
                tput reset
                reset
            fi

        elif [[ $V_FLAG -ge 3 ]]; then
            echo "$0: debug[3]: because of -n, execution of $RERUN_ROGO_TOOL ${RERUN_OPTION[*]} was disabled" 1>&2
        fi
    done
done


# All Done!!! -- Jessica Noll, Age 2
#
if [[ $V_FLAG -ge 1 ]]; then
    echo "$0: debug[1]: about to exit: $EXIT_CODE" 1>&2
fi
exit "$EXIT_CODE"
