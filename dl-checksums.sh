#!/usr/bin/env sh
set -e
MIRROR=https://github.com/runatlantis/atlantis/releases/download
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT

dl()
{
    local ver="$1"
    local lchecksums="$2"
    local os="$3"
    local arch="$4"
    local platform="${os}_${arch}"
    local file="atlantis_${platform}.zip"
    local url="${MIRROR}/${ver}/${file}"
    local shasum
    shasum=$(awk -v f="$file" '$2 == f || $2 == "*" f {print $1}' "$lchecksums")
    if [ -z "$shasum" ]; then
        echo "ERROR: $file not found in checksums for $ver" >&2
        exit 1
    fi
    if ! printf '%s' "$shasum" | grep -Eq '^[0-9a-f]{64}$'; then
        echo "ERROR: invalid sha256 '$shasum' for $file in $ver" >&2
        exit 1
    fi
    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$shasum"
}

dl_ver() {
    local ver="$1"

    # https://github.com/runatlantis/atlantis/releases/download/v0.33.0/checksums.txt
    local rchecksums="${MIRROR}/${ver}/checksums.txt"

    local lchecksums="${DIR}/atlantis_${ver}_checksums.txt"
    if ! curl -fsSL --proto '=https' --tlsv1.2 -o "$lchecksums" "$rchecksums"; then
        echo "ERROR: failed to download $rchecksums" >&2
        exit 1
    fi

    printf "  # %s\n" "$rchecksums"
    printf "  %s:\n" "$ver"
    dl "$ver" "$lchecksums" darwin amd64
    dl "$ver" "$lchecksums" darwin arm64
    dl "$ver" "$lchecksums" linux 386
    dl "$ver" "$lchecksums" linux amd64
    dl "$ver" "$lchecksums" linux arm
    dl "$ver" "$lchecksums" linux arm64
    dl "$ver" "$lchecksums" windows 386
    dl "$ver" "$lchecksums" windows amd64
}

for v in "${@:-v0.50.0}"; do
    dl_ver "$v"
done
