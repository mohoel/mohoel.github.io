#!/usr/bin/env bash
# Kopiert Lumis Update-Dateien an die alte Adresse
# https://mohoel.github.io/home-assistant-voice-display/, die in aelterer
# Firmware fest eingetragen ist.
#
#   ./bruecke.sh <Lumi-Repo> [Git-Stand, Standard origin/main]
#
# Noetig vor dem Umzug und noch einmal nach dem ersten Release mit der neuen
# Adresse. Danach fragen die Geraete die neue Adresse ab.
set -euo pipefail
repo=$1 stand=${2:-origin/main}
hier=$(cd "$(dirname "$0")" && pwd)
ziel=$hier/home-assistant-voice-display

# Die Firmware selbst muss hier liegen: Der Beta-Knopf aelterer Geraete prueft,
# ob die Firmware-Adresse mit der alten Adresse beginnt.
dateien=$(git -C "$repo" ls-tree -r --name-only "$stand" docs | grep -E '/(ota-manifest\.json|firmware\.ota\.bin)$')
rm -rf "$ziel/firmware" "$ziel/beta" "$ziel/ota-manifest.json"
for datei in $dateien; do
  mkdir -p "$(dirname "$ziel/${datei#docs/}")"
  git -C "$repo" show "$stand:$datei" > "$ziel/${datei#docs/}"
done

find "$ziel" -name ota-manifest.json | sort | while read -r m; do
  soll=$(jq -r '.builds[0].ota.md5' "$m")
  ist=$(openssl md5 -r "$(dirname "$m")/$(jq -r '.builds[0].ota.path' "$m")" | cut -d' ' -f1)
  [ "$soll" = "$ist" ] || { echo "Pruefsumme falsch: $m" >&2; exit 1; }
  echo "ok $(jq -r .version "$m") ${m#"$ziel"/}"
done
