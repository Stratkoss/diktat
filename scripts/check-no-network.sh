#!/usr/bin/env bash
# Fails if the app's sources contain networking code outside the model download.
# Usage: scripts/check-no-network.sh [repo-root] | --self-test
set -euo pipefail

DIRS="Sources App/Diktat/Sources"
FORBIDDEN='URLSession|URLRequest|NWConnection|import Network|NSURLConnection|downloadAndLoad|loadWithAutoRecovery|AsrModels\.load\(|ModelHub'
DOWNLOAD='AsrModels\.download'
DOWNLOADER='App/Diktat/Sources/ModelManager.swift'  # the only file allowed to download the model

# grep exits 1 when nothing matches (the good case); 2 or more is an error, e.g. an unreadable file.
run_grep() {
    local rc=0
    grep "$@" || rc=$?
    if [ "$rc" -gt 1 ]; then
        echo "Chyba: grep skončil s kódem $rc, kontrola neproběhla celá" >&2
        return 2
    fi
}

check() {
    cd "$1"
    local existing="" d
    for d in $DIRS; do [ -d "$d" ] && existing="$existing $d"; done
    if [ -z "$existing" ]; then
        echo "Chyba: v $1 není žádný z adresářů: $DIRS" >&2
        return 2
    fi
    local forbidden downloads
    forbidden=$(run_grep -rnE "$FORBIDDEN" $existing) || return 2
    downloads=$(run_grep -rnE "$DOWNLOAD" $existing) || return 2
    downloads=$(printf '%s\n' "$downloads" | run_grep -v "^$DOWNLOADER:") || return 2
    if [ -n "$forbidden$downloads" ]; then
        echo "Síťový kód mimo stahování modelu:" >&2
        printf '%s\n' "$forbidden" "$downloads" | sed '/^$/d' >&2
        return 1
    fi
    echo "OK: žádný síťový kód mimo $DOWNLOADER"
}

self_test() {
    local tmp out
    tmp=$(mktemp -d)
    trap "rm -rf '$tmp'" EXIT
    mkdir -p "$tmp/Sources/DiktatCore" "$tmp/App/Diktat/Sources"
    printf 'let m = try await AsrModels.download(version: .ultra)\nlet l = try AsrModels.loadLocal(from: d)\n' \
        > "$tmp/$DOWNLOADER"
    (check "$tmp" > /dev/null) || { echo "self-test: čistý strom neprošel" >&2; return 1; }
    printf 'let _ = URLSession.shared\n' > "$tmp/App/Diktat/Sources/Dictation.swift"
    if out=$(check "$tmp" 2>&1); then
        echo "self-test: porušení nebylo zachyceno" >&2
        return 1
    fi
    case "$out" in
        *"App/Diktat/Sources/Dictation.swift:1:"*) ;;
        *) echo "self-test: ve výstupu chybí soubor:řádek: $out" >&2; return 1 ;;
    esac
    rm "$tmp/App/Diktat/Sources/Dictation.swift"
    local name_code name code
    for name_code in \
        "download mimo ModelManager|let m = try await AsrModels.download(version: .ultra)" \
        "AsrModels.load|let m = try await AsrModels.load(from: d)" \
        "ModelHub|let h = ModelHub()"; do
        name=${name_code%%|*}
        code=${name_code#*|}
        printf '%s\n' "$code" > "$tmp/Sources/DiktatCore/Bad.swift"
        if (check "$tmp" > /dev/null 2>&1); then
            echo "self-test: nezachyceno: $name" >&2
            return 1
        fi
    done
    rm "$tmp/Sources/DiktatCore/Bad.swift"
    if [ "$(id -u)" != 0 ]; then  # root reads anything, so the case can't be built
        printf 'let x = 1\n' > "$tmp/Sources/DiktatCore/Unreadable.swift"
        chmod 000 "$tmp/Sources/DiktatCore/Unreadable.swift"
        if (check "$tmp" > /dev/null 2>&1); then
            echo "self-test: nečitelný soubor prošel kontrolou" >&2
            return 1
        fi
        chmod 644 "$tmp/Sources/DiktatCore/Unreadable.swift"
    fi
    echo "OK: self-test prošel"
}

if [ "${1:-}" = "--self-test" ]; then
    self_test
else
    check "${1:-$(dirname "$0")/..}"
fi
