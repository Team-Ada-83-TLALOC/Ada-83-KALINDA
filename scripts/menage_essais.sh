#!/bin/bash
#         MENAGE_ESSAIS.SH  NE GARDE DANS essais/ QUE LA DERNIERE SORTIE DE CHAQUE SCENARIO (LOT 4C)
#
#         USAGE       scripts/menage_essais.sh            (MONTRE CE QUI SERAIT RETIRE)
#                     scripts/menage_essais.sh --retirer  (LE RETIRE)
#         LES SORTIES SONT NOMMEES AAAAMMJJ_HHMMSS_SCENARIO : L'ORDRE ALPHABETIQUE EST L'ORDRE CHRONOLOGIQUE.

set -u
RACINE=$(cd "$(dirname "$0")/.." && pwd)
cd "$RACINE/essais" 2>/dev/null || { echo "PAS DE REPERTOIRE essais/"; exit 0; }

declare -A VU
N=0
for D in $(ls -d [0-9]*_[0-9]*_* 2>/dev/null | sort -r); do
	SCENARIO=${D#*_*_}
	if [ -n "${VU[$SCENARIO]:-}" ]; then
		N=$((N + 1))
		if [ "${1:-}" = --retirer ]; then rm -rf -- "$D"; else echo "A RETIRER  $D"; fi
	else
		VU[$SCENARIO]=1
	fi
done
if [ "${1:-}" = --retirer ]; then echo "$N SORTIE(S) RETIREE(S), ${#VU[@]} GARDEE(S)"
else echo "$N SORTIE(S) A RETIRER, ${#VU[@]} A GARDER (RELANCER AVEC --retirer)"; fi
