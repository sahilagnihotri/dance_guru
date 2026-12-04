#!/usr/bin/env bash
# Fetch the public Ballroom dataset (Gouyon et al., ISMIR 2004 tempo contest, 698 excerpts of 30 s)
# and the beat and downbeat annotations by Krebs, Boeck and Widmer (ISMIR 2013, CPJKU/BallroomAnnotations)
# into DerivedData/ballroom-dataset/, which is gitignored. Nothing here is committed: the annotation
# repository states no licence, and the audio is third party music.
#
# Idempotent: each archive is downloaded once, checked against its MD5 (checksums as listed by mirdata
# and the BallroomAnnotations readme) and unpacked once. Re-running does nothing when all is present.
#
# Usage: scripts/audio/fetch-ballroom-dataset.sh [dest]
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
dest="${1:-$root/DerivedData/ballroom-dataset}"
mkdir -p "$dest/archives"

md5of() { md5 -q "$1" 2>/dev/null || md5sum "$1" | cut -d' ' -f1; }

fetch() { # url file md5
  local url="$1" file="$dest/archives/$2" want="$3"
  if [[ -f "$file" && "$(md5of "$file")" == "$want" ]]; then
    echo "have $2"
    return
  fi
  echo "downloading $url"
  # The mtg.upf.edu TLS connection dropped once mid handshake (2026-12-04), so retry and resume a
  # partial file. A mismatching partial file is removed so the next run starts clean.
  curl -fL --retry 5 --retry-all-errors --connect-timeout 30 -C - -o "$file.part" "$url"
  local got
  got="$(md5of "$file.part")"
  if [[ "$got" != "$want" ]]; then
    echo "checksum mismatch for $2: got $got, want $want" >&2
    rm -f "$file.part"
    exit 1
  fi
  mv "$file.part" "$file"
}

fetch https://mtg.upf.edu/ismir2004/contest/tempoContest/data1.tar.gz data1.tar.gz 2872a3e52070bc342a4510a95e2fa0b8
fetch https://github.com/CPJKU/BallroomAnnotations/archive/master.zip annotations.zip d0c31e1a30c0caf8fd22dec25f2174cf

if [[ ! -d "$dest/BallroomData" ]]; then
  tar -xzf "$dest/archives/data1.tar.gz" -C "$dest"
fi
if [[ ! -d "$dest/BallroomAnnotations-master" ]]; then
  unzip -q "$dest/archives/annotations.zip" -d "$dest"
fi

echo "audio files: $(find "$dest/BallroomData" -name '*.wav' | wc -l | tr -d ' ')"
echo "tango excerpts: $(find "$dest/BallroomData/Tango" -name '*.wav' 2>/dev/null | wc -l | tr -d ' ')"
echo "beat files: $(find "$dest/BallroomAnnotations-master" -name '*.beats' | wc -l | tr -d ' ')"
echo "dataset at $dest"
