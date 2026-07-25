#!/usr/bin/env bash
# Structural checks for .editorconfig: section syntax, duplicate headers,
# key allowlist, and indentation of property lines.
set -u

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
CONFIG=${1:-"$ROOT_DIR/.editorconfig"}

KNOWN_KEYS=" root charset end_of_line indent_style indent_size tab_width insert_final_newline trim_trailing_whitespace max_line_length switch_case_indent "

errors=0
sections=""
current=""

fail() {
    printf 'ec-check: %s:%s: %s\n' "$CONFIG" "$1" "$2" >&2
    errors=$((errors + 1))
}

if [ ! -f "$CONFIG" ]; then
    printf 'ec-check: missing file: %s\n' "$CONFIG" >&2
    exit 2
fi

line_no=0
while IFS= read -r raw || [ -n "$raw" ]; do
    line_no=$((line_no + 1))
    line=${raw%$'\r'}

    case $line in
        '' | '#'*) continue ;;
    esac

    case $line in
        '['*)
            current=${line#?}
            current=${current%?}
            if [ -z "$current" ]; then
                fail "$line_no" "empty section header"
                continue
            fi
            case "|$sections|" in
                *"|$current|"*) fail "$line_no" "duplicate section [$current]" ;;
            esac
            sections="$sections|$current"
            continue
            ;;
    esac

    if [ -z "$current" ]; then
        fail "$line_no" "property outside of a section"
        continue
    fi

    case $line in
        $'\t'*) fail "$line_no" "property line starts with a tab" ;;
    esac

    key=${line%%=*}
    value=${line#*=}

    if [ "$key" = "$line" ]; then
        fail "$line_no" "missing '=' separator"
        continue
    fi

    key=${key#"${key%%[![:space:]]*}"}
    key=${key%"${key##*[![:space:]]}"}
    value=${value#"${value%%[![:space:]]*}"}
    value=${value%"${value##*[![:space:]]}"}

    if [ -z "$value" ]; then
        fail "$line_no" "empty value for key '$key'"
        continue
    fi

    case $KNOWN_KEYS in
        *" $key "*) ;;
        *) fail "$line_no" "unknown key '$key'" ;;
    esac
done < "$CONFIG"

if [ "$errors" -gt 0 ]; then
    printf 'ec-check: %d problem(s) found\n' "$errors" >&2
    exit 1
fi

printf 'ec-check: %s ok\n' "$CONFIG"
