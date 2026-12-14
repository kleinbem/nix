#!/usr/bin/env bash
# Lists what fills ~/.cache: size, days since its newest file changed, and which entries look
# safe to delete. Nothing else cleans ~/.cache except cargo-target-reaper (Rust targets after
# 14 days), so this report is how to find the rest. Read-only: it prints an rm line, never runs it.
# Usage: cache-report.sh [--days N] [--min-mb N] [DIR]
set -euo pipefail

usage() {
  if [ "${1:-0}" = 0 ]; then sed -n '2,5p' "$0"; else sed -n '5p' "$0" >&2; fi
  exit "${1:-0}"
}

# Prints the value after option $1, or exits with a usage error if it's missing or not a number.
number_arg() {
  if [ $# -lt 2 ] || ! [[ $2 =~ ^[0-9]+$ ]]; then
    echo "$1 needs a whole number" >&2
    usage 2
  fi
  echo "$2"
}

days=14
min_mb=500
dir="$HOME/.cache"
while [ $# -gt 0 ]; do
  case "$1" in
  --days)
    days=$(number_arg "$@")
    shift 2
    ;;
  --min-mb)
    min_mb=$(number_arg "$@")
    shift 2
    ;;
  -h | --help) usage ;;
  -*)
    echo "unknown option: $1" >&2
    usage 2
    ;;
  *)
    dir=$1
    shift
    ;;
  esac
done
# lsof prints absolute, symlink-free paths; compare against the same form.
dir=$(cd -- "$dir" && pwd -P)
base=${dir%/}
now=$(date +%s)

# One lsof call for the whole tree; per-entry calls take minutes.
scan_ok=1
open_paths=""
if command -v lsof >/dev/null; then
  open_paths=$(lsof -w -Fn +D "$dir" 2>/dev/null | sed -n 's/^n//p' || true)
else
  scan_ok=0
  echo "warning: lsof not found, can't tell which entries are in use; no rm line will be printed" >&2
fi

entries=()
for e in "$base"/* "$base"/.[!.]*; do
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
  # An entry can vanish or be unreadable between the glob and here.
  kb=$(du -sk -- "$e" 2>/dev/null | cut -f1 || true)
  [ -n "$kb" ] && [ "$((kb / 1024))" -ge "$min_mb" ] || continue
  newest=$(find "$e" -xdev -printf '%T@\n' 2>/dev/null | sort -n | tail -1 || true)
  [ -n "$newest" ] || continue
  age=$(((now - ${newest%.*}) / 86400))
  rel=${e#"$base"/}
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

if [ "${#rows[@]}" -gt 0 ]; then
  printf '%s\n' "${rows[@]}" | sort -t$'\t' -k1,1nr | while IFS=$'\t' read -r kb mark age rel note; do
    printf '%s %8s %5sd  %-48s %s\n' "$mark" "$(numfmt --to=iec --from-unit=1024 "$kb")" "$age" "$rel" "$note"
  done
fi

total_kb=$(du -sk -- "$dir" 2>/dev/null | cut -f1 || true)
echo
echo "$dir: $(numfmt --to=iec --from-unit=1024 "${total_kb:-0}") total; entries under ${min_mb} MB not listed."
open_note="nothing has it open"
[ "$scan_ok" = 1 ] || open_note="open files not checked"
echo "* = newest file at least $days days old, $open_note: $(numfmt --to=iec --from-unit=1024 "$stale_kb")."
echo "Before deleting, check it can be rebuilt (build output, downloads, app cache), not kept evidence."
if [ "${#stale[@]}" -gt 0 ] && [ "$scan_ok" = 1 ]; then
  printf 'cd %q && rm -rf --' "$dir"
  printf ' %q' "${stale[@]}"
  echo
fi
