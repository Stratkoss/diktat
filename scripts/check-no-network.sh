#!/usr/bin/env bash
# Fails if the app's sources contain networking code outside the model download.
# Usage: scripts/check-no-network.sh [repo-root] | --self-test
set -euo pipefail

DIRS="Sources App/Diktat/Sources"
FORBIDDEN='URLSession|URLRequest|NWConnection|import Network|NSURLConnection|downloadAndLoad|loadWithAutoRecovery|AsrModels\.load\(|ModelHub'
DOWNLOAD='AsrModels\.download'
DOWNLOADER='App/Diktat/Sources/ModelManager.swift'  # the only file allowed to download the model

check() {
    cd "$1"
    local existing="" d
    for d in $DIRS; do [ -d "$d" ] && existing="$existing $d"; done
    if [ -z "$existing" ]; then
        echo "Chyba: v $1 není žádný z adresářů: $DIRS" >&2
        return 2
    fi
    local hits
    # grep exits 1 when nothing matches; that is the good case.
    hits=$({
        grep -rnE "$FORBIDDEN" $existing || true
        grep -rnE "$DOWNLOAD" $existing | grep -v "^$DOWNLOADER:" || true
    })
    if [ -n "$hits" ]; then
        echo "Síťový kód mimo stahování modelu:" >&2
        echo "$hits" >&2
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
    echo "OK: self-test prošel"
}

if [ "${1:-}" = "--self-test" ]; then
    self_test
else
    check "${1:-$(dirname "$0")/..}"
fi
