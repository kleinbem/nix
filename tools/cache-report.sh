#!/usr/bin/env bash
# Lists what fills ~/.cache: size, days since its newest file changed, and which entries look
# safe to delete. Nothing else cleans ~/.cache except cargo-target-reaper (Rust targets after
# 14 days), so this report is how to find the rest. Read-only: it prints an rm line, never runs it.
# Usage: cache-report.sh [--days N] [--min-mb N] [DIR]
set -euo pipefail

days=14
min_mb=500
dir="$HOME/.cache"
while [ $# -gt 0 ]; do
  case "$1" in
  --days)
    days=$2
    shift 2
    ;;
  --min-mb)
    min_mb=$2
    shift 2
    ;;
  -h | --help)
    sed -n '2,5p' "$0"
    exit 0
    ;;
  *)
    dir=$1
    shift
    ;;
  esac
done
dir=${dir%/}
now=$(date +%s)

# One lsof call for the whole tree; per-entry calls take minutes.
open_paths=$(lsof -w -Fn +D "$dir" 2>/dev/null | sed -n 's/^n//p' || true)

entries=()
for e in "$dir"/* "$dir"/.[!.]*; do
  [ -e "$e" ] && [ ! -L "$e" ] || continue
  # cargo-targets holds one target per repo: report those, not the container.
  if [ "$(basename "$e")" = cargo-targets ] && [ -d "$e" ]; then
    for t in "$e"/*; do [ -d "$t" ] && [ ! -L "$t" ] && entries+=("$t"); done
  else
    entries+=("$e")
  fi
done

rows=()
stale_kb=0
stale=()
for e in "${entries[@]}"; do
  kb=$(du -sk -- "$e" 2>/dev/null | cut -f1)
  [ "$((kb / 1024))" -ge "$min_mb" ] || continue
  newest=$(find "$e" -xdev -printf '%T@\n' 2>/dev/null | sort -n | tail -1)
  age=$(((now - ${newest%.*}) / 86400))
  rel=${e#"$dir"/}
  name=$(basename "$e")
  note=""
  if grep -qF -- "$e/" <<<"$open_paths" || grep -qxF -- "$e" <<<"$open_paths"; then
    note="in use"
  elif [ "$age" -lt 1 ]; then
    note="changed today"
  elif [[ $rel == cargo-targets/* || $name == *-target ]]; then
    note="reaper deletes at 14d"
  fi
  [[ $name =~ -(try|proof|review|mutants)(-|$)|-[0-9]{4,}$ ]] && note="${note:+$note, }one-off name"
  mark=" "
  if [ "$age" -ge "$days" ] && [[ $note != *"in use"* ]]; then
    mark="*"
    stale_kb=$((stale_kb + kb))
    stale+=("$rel")
  fi
  rows+=("$kb	$mark	$age	$rel	$note")
done

printf '%s\n' "${rows[@]}" | sort -t$'\t' -k1,1nr | while IFS=$'\t' read -r kb mark age rel note; do
  printf '%s %8s %5sd  %-48s %s\n' "$mark" "$(numfmt --to=iec --from-unit=1024 "$kb")" "$age" "$rel" "$note"
done

total_kb=$(du -sk -- "$dir" 2>/dev/null | cut -f1)
echo
echo "$dir: $(numfmt --to=iec --from-unit=1024 "$total_kb") total; entries under ${min_mb} MB not listed."
echo "* = newest file at least $days days old and nothing has it open: $(numfmt --to=iec --from-unit=1024 "$stale_kb")."
echo "Before deleting, check it can be rebuilt (build output, downloads, app cache), not kept evidence."
if [ "${#stale[@]}" -gt 0 ]; then
  printf 'cd %q && rm -rf --' "$dir"
  printf ' %q' "${stale[@]}"
  echo
fi
