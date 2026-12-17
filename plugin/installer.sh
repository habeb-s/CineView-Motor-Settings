#!/bin/sh
set -eu
[ "$(id -u)" = 0 ] && [ -d /etc/enigma2 ] || { echo "Receiver root required"; exit 1; }
command -v opkg >/dev/null
command -v openssl >/dev/null
W=$(mktemp -d /tmp/cineview-manager.XXXXXX)
trap 'rm -rf "$W"' EXIT
cat > "$W/key.pem" <<'PUBKEY'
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
PUBKEY
BASE='https://raw.githubusercontent.com/habeb-s/CineView-Motor-Settings/main/plugin'
wget -qO "$W/version.json" "$BASE/version.json"
wget -qO "$W/version.json.sig" "$BASE/version.json.sig"
openssl dgst -sha256 -verify "$W/key.pem" -signature "$W/version.json.sig" "$W/version.json"
NAME=$(awk -F '"' '/"filename"/{print $4}' "$W/version.json")
HASH=$(awk -F '"' '/"sha256"/{print $4}' "$W/version.json")
VERSION=$(awk -F '"' '/"version"/{print $4}' "$W/version.json")
case "$VERSION" in ''|*[!0-9.]*) exit 1;; esac
[ "$NAME" = "enigma2-plugin-extensions-cineviewsettings_${VERSION}_all.ipk" ]
[ "${#HASH}" = 64 ]
case "$HASH" in *[!a-f0-9]*) exit 1;; esac
wget -qO "$W/$NAME" "$BASE/$NAME"
printf '%s  %s\n' "$HASH" "$W/$NAME" | sha256sum -c -
opkg install "$W/$NAME"
# Remove the obsolete private preview feed after successful verified installation.
rm -f /etc/opkg/cineview-preview-feed.conf /etc/enigma2/cineview-source.conf
echo "CineView Settings Manager installed. Restart Enigma2 GUI."
echo "No channel lists have been changed."
