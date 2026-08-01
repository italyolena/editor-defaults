#!/usr/bin/env bash
# Resolve the effective .editorconfig properties for a single path.
set -u

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
CONFIG=${EC_CONFIG:-"$ROOT_DIR/.editorconfig"}
TARGET=${1:-}

if [ -z "$TARGET" ]; then
    printf 'usage: ec-report.sh <path>\n' >&2
    exit 2
fi

if [ ! -f "$CONFIG" ]; then
    printf 'ec-report: missing file: %s\n' "$CONFIG" >&2
    exit 2
fi

trim() {
    local text=$1
    text=${text#"${text%%[![:space:]]*}"}
    text=${text%"${text##*[![:space:]]}"}
    printf '%s' "$text"
}

# Section globs may carry one brace group, for example *.{js,ts}.
# Each alternative is expanded and matched with a plain shell glob.
matches_section() {
    local section=$1 path=$2 alt prefix rest middle suffix
    if [[ $section == *'{'*'}'* ]]; then
        prefix=${section%%"{"*}
        rest=${section#*"{"}
        middle=${rest#"{"}
        middle=${middle%"}"}
        suffix=${rest#*"}"}
        local IFS=','
        for alt in $middle; do
            # shellcheck disable=SC2254
            case $path in
                $prefix$alt$suffix) return 0 ;;
            esac
        done
        return 1
    fi
    # shellcheck disable=SC2254
    case $path in
        $section) return 0 ;;
    esac
    return 1
}

declare -A values=()
declare -a order=()
current=""
active=0

while IFS= read -r raw || [ -n "$raw" ]; do
    line=${raw%$'\r'}

    case $line in
        '' | '#'*) continue ;;
    esac

    case $line in
        '['*)
            current=${line#?}
            current=${current%?}
            if matches_section "$current" "$TARGET"; then
                active=1
            else
                active=0
            fi
            continue
            ;;
    esac

    if [ "$active" -ne 1 ]; then
        continue
    fi

    key=${line%%=*}
    value=${line#*=}
    key=$(trim "$key")
    value=$(trim "$value")

    if [ -z "$key" ]; then
        continue
    fi

    if [ -z "${values[$key]+set}" ]; then
        order+=("$key")
    fi
    values[$key]=$value
done < "$CONFIG"

for key in "${order[@]}"; do
    printf '%s=%s\n' "$key" "${values[$key]}"
done
