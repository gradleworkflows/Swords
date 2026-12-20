#!/bin/sh
# Run on your PC inside your clone of the Swords repo.
#   sh push_parts.sh /path/to/cc0_swords [part_mb=50] [per_push=4]
# Takes a folder or a .zip. A folder is packed (images are already compressed, so no gzip), cuts it into parts into incoming/,
# then commits and pushes a few parts at a time. If a push fails it retries; run it again after a stop and it continues.
SRC="$1"; MB="${2:-50}"; PER="${3:-4}"
[ -e "$SRC" ] || { echo "usage: sh push_parts.sh /path/to/cc0_swords(.zip) [part_mb] [per_push]"; exit 1; }
git rev-parse --git-dir >/dev/null 2>&1 || { echo "STOP: run this inside your clone of the Swords repo (cd ~/Desktop/Swords), not in another folder."; exit 1; }
mkdir -p incoming
if ! ls incoming/swords_*.part >/dev/null 2>&1; then
  if [ -f "$SRC" ]; then   # a zip (or any single file): cut it as it is
    split -b "${MB}m" -d -a 4 "$SRC" incoming/swords_
  else
    tar cf - -C "$(dirname "$SRC")" "$(basename "$SRC")" | split -b "${MB}m" -d -a 4 - incoming/swords_
  fi
  for f in incoming/swords_[0-9]*; do case "$f" in *.part) ;; *) mv "$f" "$f.part";; esac; done
fi
n=0
for f in incoming/swords_*.part; do
  git ls-files --error-unmatch "$f" >/dev/null 2>&1 && continue
  git add "$f"; n=$((n+1))
  if [ $((n % PER)) -eq 0 ]; then
    git commit -q -m "sword photo parts (batch $n)"
    until git push -q origin main; do echo "push failed, retrying in 15 s"; sleep 15; done
  fi
done
git commit -q -m "sword photo parts (last batch)" 2>/dev/null
until git push -q origin main; do echo "push failed, retrying in 15 s"; sleep 15; done
echo "done"
