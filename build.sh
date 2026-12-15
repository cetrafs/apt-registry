#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Build the cetrafs apt repository from the GitHub releases of the
# projects below. Nothing is stored here: the releases are the only
# source of truth, and every run rebuilds the whole repository from
# them, so it can be thrown away and regenerated at any time.
#
#   build.sh manifest          print what the releases hold, one .deb per
#                              line; a run whose manifest matches the
#                              published one has nothing to do
#   build.sh build <out-dir>   download every .deb and write an UNSIGNED
#                              repository (pool/, dists/) into <out-dir>
#
# Needs gh (with GH_TOKEN), dpkg-deb and apt-ftparchive.
set -euo pipefail

SOURCES="cetrafs/cetrafs cetrafs/cetrafs-proxmox"
SUITE=trixie
COMPONENT=main
ARCHES="amd64"

die() { echo "build.sh: $*" >&2; exit 1; }

# One line per .deb in a published (not draft) release:
#   <repo> <tag> <asset name> <size> <updated_at>
manifest() {
    local r
    for r in $SOURCES; do
        gh api --paginate "repos/$r/releases" --jq \
            ".[] | select(.draft | not) | .tag_name as \$t | .assets[]
             | select(.name | endswith(\".deb\"))
             | \"$r \(\$t) \(.name) \(.size) \(.updated_at)\""
    done | LC_ALL=C sort
}

build() {
    local out="$1" dl r tag name deb pkg ver arch dest a n=0
    [ -n "$out" ] || die "usage: build.sh build <out-dir>"
    [ ! -e "$out" ] || die "$out already exists"
    dl="$(mktemp -d)"
    trap 'rm -rf "$dl"' RETURN

    manifest >"$dl/manifest"
    [ -s "$dl/manifest" ] || die "the releases hold no .deb at all"

    while read -r r tag name _; do
        mkdir -p "$dl/$r/$tag"
        [ -e "$dl/$r/$tag/$name" ] ||
            gh release download "$tag" --repo "$r" --pattern "$name" --dir "$dl/$r/$tag"
        deb="$dl/$r/$tag/$name"
        pkg="$(dpkg-deb -f "$deb" Package)"
        ver="$(dpkg-deb -f "$deb" Version)"
        arch="$(dpkg-deb -f "$deb" Architecture)"
        case " all $ARCHES " in
            *" $arch "*) ;;
            *) echo "skip  $name: architecture $arch is not served"; continue ;;
        esac
        [ "$name" = "${pkg}_${ver}_${arch}.deb" ] ||
            die "$r $tag: $name holds ${pkg}_${ver}_${arch}"
        dest="$out/pool/$COMPONENT/${pkg:0:1}/$pkg/$name"
        if [ -e "$dest" ]; then
            # Two releases carrying the same package version must carry
            # the same bytes; anything else is two packages under one name.
            cmp -s "$deb" "$dest" || die "$name differs between releases"
            continue
        fi
        mkdir -p "${dest%/*}"
        cp "$deb" "$dest"
        n=$((n + 1))
        echo "add   $r $tag $name"
    done <"$dl/manifest"

    cp "$dl/manifest" "$out/manifest.txt"
    for a in $ARCHES; do
        mkdir -p "$out/dists/$SUITE/$COMPONENT/binary-$a"
        (cd "$out" && apt-ftparchive --arch "$a" packages "pool/$COMPONENT") \
            >"$out/dists/$SUITE/$COMPONENT/binary-$a/Packages"
        gzip -9nk "$out/dists/$SUITE/$COMPONENT/binary-$a/Packages"
    done
    apt-ftparchive \
        -o APT::FTPArchive::Release::Origin=cetrafs \
        -o APT::FTPArchive::Release::Label=cetrafs \
        -o APT::FTPArchive::Release::Suite="$SUITE" \
        -o APT::FTPArchive::Release::Codename="$SUITE" \
        -o APT::FTPArchive::Release::Architectures="$ARCHES" \
        -o APT::FTPArchive::Release::Components="$COMPONENT" \
        -o APT::FTPArchive::Release::Description="cetrafs packages for Debian $SUITE and Proxmox VE" \
        release "$out/dists/$SUITE" >"$dl/Release"
    mv "$dl/Release" "$out/dists/$SUITE/Release"
    echo "built $n package(s) into $out"
}

case "${1:-}" in
    manifest) manifest ;;
    build) build "${2:-}" ;;
    *) die "usage: build.sh manifest | build <out-dir>" ;;
esac
