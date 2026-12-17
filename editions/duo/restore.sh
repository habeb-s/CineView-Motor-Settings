#!/bin/sh
# CineView Motor Settings | habeb-s (c) 2026
set -eu
if [ -t 1 ] && [ "${TERM:-dumb}" != dumb ] && [ -z "${NO_COLOR:-}" ]; then
 C="$(printf '\033[36m')"; G="$(printf '\033[32m')"; Y="$(printf '\033[33m')"; R="$(printf '\033[31m')"; N="$(printf '\033[0m')"
else C= G= Y= R= N=; fi
say(){ printf '%s%s%s\n' "$1" "$2" "$N"; }
fail(){ say "$R" "ERROR: $*"; exit 1; }
[ "$(id -u)" = 0 ] || fail 'Root privileges required.'
BD=/etc/enigma2/cineview-backups
[ "$#" = 1 ] || fail "Usage: sh $BD/restore.sh $BD/<backup>.tar"
case "$1" in "$BD/"*.tar) ;; *) fail 'Specify a CineView backup archive.';; esac
ARCHIVE=$1
NAME=${ARCHIVE##*/}
[ "$ARCHIVE" = "$BD/$NAME" ] && [ -f "$ARCHIVE" ] && [ ! -L "$ARCHIVE" ] || fail 'Invalid backup file.'
for x in tar grep wget mktemp awk cp sync; do command -v "$x" >/dev/null || fail "Missing utility: $x"; done
WORK=$(mktemp -d /tmp/cineview-restore.XXXXXX)
LOCK=/tmp/cineview-settings.install.lock
if ! mkdir "$LOCK" 2>/dev/null; then rm -rf "$WORK"; fail 'Another operation is running.'; fi
CHANGED=0
COMMITTED=0
SAFETY="$BD/pre-restore-$(date +%Y%m%d-%H%M%S)-$$.tar"
reload(){ wget -qO "$WORK/reload" 'http://127.0.0.1/web/servicelistreload?mode=0' && grep -Eq '<e2state>[Tt]rue</e2state>' "$WORK/reload"; }
apply(){
 src=$1
 for f in /etc/enigma2/userbouquet.*.tv /etc/enigma2/userbouquet.*.radio /etc/enigma2/lamedb5 /etc/enigma2/satellites.xml /etc/tuxbox/satellites.xml; do
  if [ -f "$f" ] && [ ! -f "$src/$f" ]; then rm -f "$f" || return 1; fi
 done
 for f in "$src"/etc/enigma2/* "$src"/etc/tuxbox/*; do
  [ -f "$f" ] || continue
  [ ! -L "$f" ] || return 1
  cp "$f" "/${f#"$src"/}" || return 1
 done
 sync
}
cleanup(){
 rc=$?
 trap - EXIT HUP INT TERM
 if [ "$CHANGED" = 1 ] && [ "$COMMITTED" = 0 ]; then
  say "$Y" 'Restore failed; recovering pre-restore channel files.'
  if apply "$WORK/current" && reload; then say "$G" 'Pre-restore channel files recovered.'; else say "$R" "Recovery needs attention: $SAFETY"; fi
 fi
 rm -rf "$WORK"; rmdir "$LOCK" 2>/dev/null || :
 exit "$rc"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
say "$C" 'CINEVIEW MOTOR SETTINGS | DIRECT RESTORE'
say "$Y" "Restoring: $ARCHIVE"
# Only channel files from trusted local CineView archives are accepted.
tar -tf "$ARCHIVE" > "$WORK/members" || fail 'Unreadable backup.'
tar -tvf "$ARCHIVE" > "$WORK/details" || fail 'Unreadable backup.'
awk 'substr($0,1,1)!="-" {exit 1}' "$WORK/details" || fail 'Backup contains non-regular files.'
while IFS= read -r n; do
 case "$n" in etc/enigma2/lamedb|etc/enigma2/lamedb5|etc/enigma2/bouquets.tv|etc/enigma2/bouquets.radio|etc/enigma2/satellites.xml|etc/tuxbox/satellites.xml) ;;
 etc/enigma2/userbouquet.*.tv|etc/enigma2/userbouquet.*.radio)
  case "${n#etc/enigma2/}" in */*) fail 'Unsafe archive path.';; esac;;
 *) fail "Unexpected archive member: $n";;
 esac
done < "$WORK/members"
mkdir "$WORK/previous" "$WORK/current"
tar -xf "$ARCHIVE" -C "$WORK/previous" || fail 'Extraction failed.'
# Never remove a satellite that is configured in the current tuner settings.
python3 - "$WORK/previous" <<'CINEVIEW_XML' || fail 'Cannot preserve configured orbital positions; no files changed.'
import sys, re, os, copy, xml.etree.ElementTree as ET
from pathlib import Path
base=Path(sys.argv[1])
settings=Path("/etc/enigma2/settings").read_text(errors="replace")
required=set(map(int,re.findall(r"(?m)^config\.Nims\.\d+\.advanced\.sat\.(\d+)\.",settings)))
required.update(int(x) for x in re.findall(r"(?m)^config\.Nims\.\d+\.(?:diseqc[ABCD]|advanced\.sats|lastsatrotorposition)=(\d+)$",settings))
required={p%3600 for p in required}
paths=("etc/tuxbox/satellites.xml","etc/enigma2/satellites.xml")
prior={}
for name in paths:
    p=Path("/")/name
    if p.is_file():
        for sat in ET.parse(p).getroot().findall("sat"):
            prior[(int(sat.attrib["position"])%3600)]=sat
for name in paths:
    p=base/name
    if not p.is_file():continue
    tree=ET.parse(p)
    root=tree.getroot()
    positions={(int(s.attrib["position"])%3600) for s in root.findall("sat")}
    missing=(required & prior.keys())-positions
    if missing:
        for pos in sorted(missing):root.append(copy.deepcopy(prior[pos]))
        tree.write(str(p),encoding="UTF-8",xml_declaration=True)
        print("Preserved configured orbital positions during restore:",", ".join(map(str,sorted(missing))))
CINEVIEW_XML
for n in lamedb bouquets.tv bouquets.radio; do [ -s "$WORK/previous/etc/enigma2/$n" ] || fail "Missing $n"; done
wget -qO "$WORK/about" http://127.0.0.1/web/about && grep -q e2about "$WORK/about" || fail 'Local OpenWebif unavailable.'
set -- etc/enigma2/lamedb etc/enigma2/bouquets.tv etc/enigma2/bouquets.radio
for f in /etc/enigma2/lamedb5 /etc/enigma2/userbouquet.*.tv /etc/enigma2/userbouquet.*.radio /etc/tuxbox/satellites.xml /etc/enigma2/satellites.xml; do
 [ ! -f "$f" ] || set -- "$@" "${f#/}"
done
tar -cf "$SAFETY" -C / "$@" && tar -xf "$SAFETY" -C "$WORK/current" || fail 'Pre-restore backup failed.'
say "$G" "[OK] Safety backup: $SAFETY"
CHANGED=1
apply "$WORK/previous" || fail 'Restore copy failed.'
reload || fail 'Reload failed.'
COMMITTED=1
say "$G" 'CHANNEL RESTORE SUCCESSFUL'
say "$Y" 'Restarting Enigma2 GUI (not rebooting receiver)...'
OLDPID=$(pidof enigma2 2>/dev/null || :)
wget -qO "$WORK/restart" 'http://127.0.0.1/web/powerstate?newstate=3' || :
i=0
while [ "$i" -lt 20 ]; do
 sleep 1
 NEWPID=$(pidof enigma2 2>/dev/null || :)
 if [ -n "$OLDPID" ] && [ -n "$NEWPID" ] && [ "$NEWPID" != "$OLDPID" ]; then say "$G" '[OK] Enigma2 GUI process restarted.'; exit 0; fi
 i=$((i+1))
done
say "$Y" 'GUI restart not verified. Restart GUI manually if needed.'
