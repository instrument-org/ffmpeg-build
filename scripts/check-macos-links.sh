#!/bin/bash
# Usage: check-macos-links.sh <archive dir>
# Every program and library in a macOS archive links only the system's own
# libraries and the archive's, found relative to the program, and runs on
# macOS 11. Reads the load commands, so it needs no run on that system.
set -euo pipefail
dir=$1 ours=@executable_path/../lib/
failed=0
fail() { echo "$1"; failed=1; }
for f in "$dir"/bin/* "$dir"/lib/*; do
  echo "${f#"$dir"/}"
  while read -r dep; do
    case $dep in
      /usr/lib/* | /System/Library/*) ;;
      "$ours"*)
        echo "  $dep"
        [[ -f $dir/lib/${dep#"$ours"} ]] || fail "  $dep is not in lib/"
        ;;
      *) fail "  links $dep, outside the system and the archive" ;;
    esac
  done < <(otool -L "$f" | tail -n +2 | awk '{print $1}')
  load=$(otool -l "$f")
  if grep -A2 LC_RPATH <<<"$load" | grep path; then fail "  has an rpath"; fi
  minos=$(awk '$1 == "minos" {print $2}' <<<"$load")
  [[ $minos == 11.0 ]] || fail "  needs macOS ${minos:-unknown}, expected 11.0"
done
exit $failed
