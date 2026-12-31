#!/usr/bin/env bash
# Check the executable's imported symbols, independent of the runner's glibc.
set -euo pipefail
export LC_ALL=C
binary=${1:?Expected the path to xmrig-proxy}
case ${2:?Expected a release suffix} in
    lin64|lin-arm64) limit=2.38 ;;
    lin64-compat)    limit=2.10 ;;
    *) echo "Unknown Linux package: $2" >&2; exit 1 ;;
esac

versions=$(readelf --version-info --wide "$binary")
highest=$(sed -nE 's/.*Name: GLIBC_([0-9.]+) .*/\1/p' <<< "$versions" | sort -V | tail -1)
if [[ -z $highest ]]; then
    echo 'No imported glibc symbol versions found' >&2
    exit 1
fi
echo "$2 requires GLIBC_$highest (limit GLIBC_$limit)"
if [[ $(printf '%s\n' "$highest" "$limit" | sort -V | tail -1) != "$limit" ]]; then
    exit 1
fi
if [[ $2 == lin64-compat ]]; then
    dynamic=$(readelf -d --wide "$binary")
    if grep -E 'NEEDED.*lib(stdc\+\+|gcc_s|ssl|crypto|uv)\.' <<< "$dynamic"; then
        echo 'Unexpected shared dependency in compatibility package' >&2
        exit 1
    fi
fi
