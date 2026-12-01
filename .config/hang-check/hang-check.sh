#!/bin/bash
# Record who is stuck during a UI hang, before anything gets killed or restarted.
# Prints the report dir on line 1, then one "pid<TAB>name" line per app WindowServer marks Not Responding.
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$HOME/Library/Logs/HangCheck/$(date +%Y-%m-%d_%H%M%S)"
mkdir -p "$OUT"

"$HERE/unresponsive" --all > "$OUT/apps.txt" 2>&1
grep -F $'\tNOT RESPONDING' "$OUT/apps.txt" | cut -f1,2 > "$OUT/unresponsive.txt"

lsappinfo front > "$OUT/front.txt" 2>&1
lsappinfo info -all "$(lsappinfo front)" >> "$OUT/front.txt" 2>&1
ps -axo pid,ppid,stat,%cpu,%mem,rss,lstart,comm > "$OUT/ps.txt"
cp /tmp/skhd_"$USER".*.log "$OUT/" 2>/dev/null

# Samples: every hung app, plus the event-tap apps that sit in the input path
sample_one() { sample "$1" 3 -mayDie -file "$OUT/sample-$1-${2//[^A-Za-z0-9]/_}.txt" >/dev/null 2>&1; }
while IFS=$'\t' read -r pid name; do
	sample_one "$pid" "$name" &
done < "$OUT/unresponsive.txt"
for name in skhd Rex; do
	for pid in $(pgrep -x "$name"); do sample_one "$pid" "$name" & done
done

# The unified log survives kills and reboots, but grab the window now while it is easy to find
log show --last 20m --style compact \
	--predicate 'process == "WindowServer" OR process == "loginwindow" OR process == "skhd" OR process == "Rex"' \
	> "$OUT/log.txt" 2>&1 < /dev/null &

wait
echo "$OUT"
cat "$OUT/unresponsive.txt"
