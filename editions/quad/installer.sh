#!/bin/sh
# CineView Motor Settings — habeb-s © 2026
set -eu
BASE=https://raw.githubusercontent.com/habeb-s/CineView-Motor-Settings/main/editions/quad
if [ -t 1 ] && [ "${TERM:-dumb}" != dumb ] && [ -z "${NO_COLOR:-}" ]; then
 C="$(printf '\033[36m')"; G="$(printf '\033[32m')"; Y="$(printf '\033[33m')"; R="$(printf '\033[31m')"; B="$(printf '\033[34m')"; N="$(printf '\033[0m')"
else C= G= Y= R= B= N=; fi
say(){ printf '%s%s%s\n' "$1" "$2" "$N"; }
fail(){ say "$R" "ERROR: $*"; exit 1; }
step(){ say "$B" "$*"; }
ok(){ say "$G" "[OK] $*"; }
say "$C" '=================================================='
say "$C" '      CINEVIEW QUAD SETTINGS | SMART INSTALLER'
say "$C" '              habeb-s (c) 2026'
say "$C" '=================================================='
[ "$(id -u)" = 0 ] || fail 'Root privileges required.'
[ -d /etc/enigma2 ] && [ -f /etc/enigma2/lamedb ] || fail 'Enigma2 database not found.'
for x in wget sha256sum openssl unzip tar awk grep mktemp df; do command -v "$x" >/dev/null || fail "Missing utility: $x"; done
MODEL=$(cat /proc/stb/info/model 2>/dev/null || uname -m)
printf 'Receiver: %s | Architecture: %s\n' "$MODEL" "$(uname -m)"
say "$Y" 'Existing channel lists will be replaced. Tuner and motor configuration will not be edited.'
WORK=$(mktemp -d /tmp/cineview-settings.XXXXXX)
LOCK=/tmp/cineview-settings.install.lock
if ! mkdir "$LOCK" 2>/dev/null; then rm -rf "$WORK"; fail 'Another installation is running.'; fi
BACKUP=; MUTATED=0; DONE=0
cleanup(){
 code=$?
 trap - EXIT HUP INT TERM
 if [ "$MUTATED" = 1 ] && [ "$DONE" = 0 ]; then
  say "$Y" 'Restoring previous channel files...'
  if [ -n "$BACKUP" ]; then
   for f in /etc/enigma2/userbouquet.*.tv /etc/enigma2/userbouquet.*.radio /etc/enigma2/lamedb5; do [ ! -f "$f" ] || rm -f "$f"; done
   if tar -xf "$BACKUP" -C /; then say "$Y" 'Backup restored on disk; reload Enigma2 before use.'; else say "$R" "Automatic restore failed: $BACKUP"; fi
  fi
 fi
 rm -rf "$WORK"; rmdir "$LOCK" 2>/dev/null || :
 exit "$code"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
step '[1/8] Downloading release manifest'
wget -O "$WORK/version.json" "$BASE/version.json" || fail 'Manifest download failed.'
wget -qO "$WORK/version.json.sig" "$BASE/version.json.sig" || fail 'Release signature download failed.'
cat > "$WORK/release-public.pem" <<'CINEVIEW_PUBLIC_KEY'
-----BEGIN PUBLIC KEY-----
MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEAq0qYlP58BC562mTKh3zZ
l+SYt46NCc5I/w88alWE01oyFExNmIuBx9eywPYD2GLKU2rbPelvDKpwVBW6nBve
wyazEtJA12mbYnZahzyxu57Daf+XQMPVvF7QIWswB+OgrzSY/4eDiUSPjWC2YJ4j
TcCwMMyHrHYKsE0Rhlb6oNWIinwRva457cxxvLSBukLlTHUTGApQ94HRADgqQQ6R
3eybKZro15BC0Zzfq3mlpHQZE1K9AezW5WisDpmYLWxPjqI2t/bWoij2kDRbOGIn
vUTM0BaAOvCTylaMNPfKyjlYT1tKm9xM4b1CUiSvs4QcwrTVIJ6fKc2GU6N9wVay
MdKbpv09VSW45zbmK/sa+JG9CMo8OU8TaBjhTZvnjoEIrhSNlyde7pM+HlZ415oy
3mySzxlaKVMqbRRqej/PZSH6+gxolh01JGBqjKKmIUK0jRnUEqpSDVlI6mem+yU6
VI0MjjF1qAGbuvcmkdbVqDoXK8QC5DPKs+s8benhDXDLAgMBAAE=
-----END PUBLIC KEY-----
CINEVIEW_PUBLIC_KEY
openssl dgst -sha256 -verify "$WORK/release-public.pem" -signature "$WORK/version.json.sig" "$WORK/version.json" || fail 'Release digital signature invalid.'
ok 'Digital signature verified'

HASH=$(awk -F '"' '/"sha256"/{print $4}' "$WORK/version.json")
VERSION=$(awk -F '"' '/"version"/{print $4}' "$WORK/version.json")
case "$HASH" in *[!a-f0-9]*|'') fail 'Invalid checksum';; esac
[ "${#HASH}" = 64 ] || fail 'Invalid checksum length'
printf 'Release: %s\n' "$VERSION"
step '[2/8] Downloading channel package'
wget -O "$WORK/package.zip" "$BASE/releases/CineView-Quad-Settings.zip" || fail 'Package download failed.'
step '[3/8] Verifying package'
printf '%s  %s\n' "$HASH" "$WORK/package.zip" | sha256sum -c - || fail 'Checksum mismatch.'
if command -v python3 >/dev/null 2>&1; then
 python3 -c 'import sys,zipfile; z=zipfile.ZipFile(sys.argv[1]); sys.exit(1 if z.testzip() is not None else 0)' "$WORK/package.zip" || fail 'Invalid archive.'
else
 unzip -t "$WORK/package.zip" >/dev/null || fail 'Invalid archive.'
fi
mkdir "$WORK/data"
unzip -q "$WORK/package.zip" -d "$WORK/data" || fail 'Extraction failed.'
for f in lamedb bouquets.tv bouquets.radio satellites.xml; do [ -s "$WORK/data/$f" ] || fail "Missing $f"; done
for f in "$WORK/data/"*; do
 [ -f "$f" ] && [ ! -L "$f" ] || fail 'Unexpected package entry.'
 case "${f##*/}" in lamedb|bouquets.tv|bouquets.radio|satellites.xml|userbouquet.*.tv|userbouquet.*.radio) ;; *) fail "Unexpected file: $f";; esac
done
ok 'Package verified'
wget -qO "$WORK/restore.sh" "$BASE/restore.sh" || fail 'Restore utility download failed.'
RESTORE_HASH=$(awk -F '"' '/"restore_sha256"/{print $4}' "$WORK/version.json")
case "$RESTORE_HASH" in *[!a-f0-9]*|'') fail 'Invalid restore checksum';; esac
[ "${#RESTORE_HASH}" = 64 ] || fail 'Invalid restore checksum length.'
printf '%s  %s\n' "$RESTORE_HASH" "$WORK/restore.sh" | sha256sum -c - || fail 'Restore utility checksum mismatch.'
sh -n "$WORK/restore.sh" || fail 'Invalid restore utility.' 
step '[4/8] Creating backup'
BD=/etc/enigma2/cineview-backups
mkdir -p "$BD"
BACKUP="$BD/$(date +%Y%m%d-%H%M%S)-$$.tar"
set -- etc/enigma2/lamedb etc/enigma2/bouquets.tv etc/enigma2/bouquets.radio
for f in /etc/enigma2/lamedb5 /etc/enigma2/userbouquet.*.tv /etc/enigma2/userbouquet.*.radio /etc/tuxbox/satellites.xml /etc/enigma2/satellites.xml; do
 [ ! -f "$f" ] || set -- "$@" "${f#/}"
done
tar -cf "$BACKUP" -C / "$@" || fail 'Backup failed.'
tar -tf "$BACKUP" >/dev/null || fail 'Backup verification failed.'
ok "Backup: $BACKUP"
cp "$WORK/restore.sh" "$BD/restore.sh.tmp" && chmod 700 "$BD/restore.sh.tmp" && mv "$BD/restore.sh.tmp" "$BD/restore.sh" || fail 'Cannot save restore utility.'
# Preserve the first successful backup path for easy reference.
if [ ! -f "$BD/first-backup.txt" ]; then printf '%s\n' "$BACKUP" > "$BD/first-backup.txt"; fi
say "$C" 'DIRECT RESTORE COMMAND (save this command):'
printf 'sh %s/restore.sh %s\n' "$BD" "$BACKUP"
# Stop before changing files unless local OpenWebif reload works.
step '[5/8] Checking channel reload support'
wget -qO "$WORK/about" 'http://127.0.0.1/web/about' || fail 'Local OpenWebif unavailable; no files changed.'
grep -q 'e2about' "$WORK/about" || fail 'Unexpected OpenWebif response.'
[ -f /etc/tuxbox/satellites.xml ] || fail 'Unsupported satellites.xml location.'
# Preserve orbital positions supplied by the receiver, even if this edition has no channels there.
python3 - "$WORK/data/satellites.xml" /etc/tuxbox/satellites.xml /etc/enigma2/satellites.xml <<'CINEVIEW_XML' || fail 'Cannot preserve existing satellite positions; no files changed.'
import sys, os, copy, xml.etree.ElementTree as ET
target=sys.argv[1]
tree=ET.parse(target)
root=tree.getroot()
assert root.tag=="satellites"
positions={(int(s.attrib["position"])%3600) for s in root.findall("sat")}
added=[]
for path in sys.argv[2:]:
    if not os.path.isfile(path): continue
    previous=ET.parse(path).getroot()
    assert previous.tag=="satellites"
    for sat in previous.findall("sat"):
        pos=(int(sat.attrib["position"])%3600)
        if pos not in positions:
            root.append(copy.deepcopy(sat))
            positions.add(pos)
            added.append(pos)
if added:
    tree.write(target,encoding="UTF-8",xml_declaration=True)
    print("Preserved existing orbital positions:",", ".join(map(str,added)))
CINEVIEW_XML
step '[6/8] Installing verified channel files'
MUTATED=1
# Remove stale secondary database only after backup. Enigma2 may regenerate it.
rm -f /etc/enigma2/lamedb5
for f in "$WORK/data/"*; do
 n=${f##*/}
 case "$n" in satellites.xml) cp "$f" /etc/tuxbox/satellites.xml; [ ! -f /etc/enigma2/satellites.xml ] || cp "$f" /etc/enigma2/satellites.xml;; *) cp "$f" "/etc/enigma2/$n";; esac
done
for f in /etc/enigma2/userbouquet.*.tv /etc/enigma2/userbouquet.*.radio; do [ ! -f "$f" ] || [ -f "$WORK/data/${f##*/}" ] || rm -f "$f"; done
sync
step '[7/8] Reloading channel database'
wget -qO "$WORK/reload" 'http://127.0.0.1/web/servicelistreload?mode=0' || fail 'Reload request failed.'
grep -Eq '<e2state>[Tt]rue</e2state>' "$WORK/reload" || fail 'Reload not confirmed.'
step '[8/8] Restarting Enigma2 GUI (not rebooting receiver)'
sync
# Commit only after successful file installation and reload. GUI restart is a separate operation.
DONE=1
OLDPID=$(pidof enigma2 2>/dev/null || :)
BOOTID=$(cat /proc/sys/kernel/random/boot_id)
say "$Y" 'Requesting GUI restart; HTTP disconnect is expected.'
wget -T 10 -qO "$WORK/restart" 'http://127.0.0.1/web/powerstate?newstate=3' || :
i=0
GUI_OK=0
while [ "$i" -lt 40 ]; do
 NEWPID=$(pidof enigma2 2>/dev/null || :)
 if [ -n "$OLDPID" ] && [ -n "$NEWPID" ] && [ "$NEWPID" != "$OLDPID" ] && [ "$(cat /proc/sys/kernel/random/boot_id)" = "$BOOTID" ]; then
  if wget -qO "$WORK/ready" http://127.0.0.1/web/about && grep -q e2about "$WORK/ready"; then
   GUI_OK=1; break
  fi
 fi
 sleep 1
 i=$((i+1))
done
if [ "$GUI_OK" = 1 ]; then
 ok "GUI restarted and ready ($OLDPID -> $NEWPID); receiver not rebooted."
else
 say "$Y" 'Channel files installed; GUI restart could not be verified.'
fi
say "$G" 'CHANNEL INSTALLATION SUCCESSFUL' 
printf 'Release: %s\nBackup: %s\n' "$VERSION" "$BACKUP"
say "$C" 'DIRECT RESTORE COMMAND:'
printf 'sh %s/restore.sh %s\n' "$BD" "$BACKUP"
say "$C" 'Thank you for using CineView Motor Settings.' 
