#!/bin/sh
# HARKit must not import full Foundation except as the fallback of
# `#if canImport(FoundationEssentials)` (see CONSTRAINTS.md). The one exception is the
# URLRequest adapter, which is compiled only with the `URLRequest` trait.
set -eu
status=0
adapter='Sources/HARKit/URLRequest+HAR.swift'
# `public import` (SE-0409, InternalImportsByDefault) counts as an import too.
for file in $(grep -rlE '^(public )?import Foundation$' Sources/HARKit || true); do
    [ "$file" = "$adapter" ] && continue
    if ! grep -B3 -E '^(public )?import Foundation$' "$file" | grep -q '#else'; then
        echo "$file: 'import Foundation' outside the FoundationEssentials fallback"
        status=1
    fi
done
if grep -rnE '^(public )?import FoundationNetworking$' Sources/HARKit | grep -v "^$adapter:"; then
    echo "HARKit must import FoundationNetworking only in $adapter"
    status=1
fi
if ! grep -m1 '^#' "$adapter" | grep -qx '#if HARKIT_URLREQUEST'; then
    echo "$adapter: must be compiled only with the URLRequest trait"
    status=1
fi
exit "$status"
