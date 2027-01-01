#!/usr/bin/env zsh
# Run with zsh -f tests/hdd.zsh. Only the text filters use external programs.
(
    emulate -L zsh
    readonly awk_bin=$(command -v awk) grep_bin=$(command -v grep)
    readonly sed_bin=$(command -v sed) tr_bin=$(command -v tr)
    path=()
    awk()  { "$awk_bin" "$@" }
    grep() { "$grep_bin" "$@" }
    sed()  { "$sed_bin" "$@" }
    tr()   { "$tr_bin" "$@" }

    font() { : }
    ls() { printf '%s\n' sda sdb sdc }
    lsblk() {
        case "$*" in
            '-d -o NAME,ROTA') printf '%s\n' 'sda 1' 'sdb 0' 'sdc 0' ;;
            '-o NAME,LABEL') printf '%s\n' 'sda1 Data' ;;
        esac
    }
    sudo() {
        case "$*" in
            'echo -n') return 0 ;;
            'hdparm -C /dev/sda') printf '\n/dev/sda:\n drive state is:  active/idle\n' ;;
            'hdparm -y /dev/sda') printf '\n/dev/sda:\n issuing standby command\n' ;;
            'hdparm -C /dev/sdd') printf 'open failed:\nno device\n'; return 1 ;;
            *) print -r -- "Unexpected command: $*"; return 1 ;;
        esac
    }
    source "${0:A:h:h}/.zshrc.d/hdd.zsh" || exit 1

    check_output() {
        local expected=$1 text=$2 output rc
        shift 2
        output=$(hdd "$@" 2>&1)
        rc=$?
        if [[ $rc != $expected || $output != *"$text"* || $output == *'§§§'* ]]; then
            print -ru2 -- "hdd $* failed the output check (exit $rc)"
            print -ru2 -- "$output"
            exit 1
        fi
    }

    # Auto-discovery should only send the request to the non-SSD drive.
    check_output 0 '/dev/sda │ active/idle' status
    check_output 0 '/dev/sda: issued standby command' standby sda
    check_output 1 'open failed: no device' check sdd
    check_output 1 '/dev/invalid is not a valid drive.' temp invalid
)
