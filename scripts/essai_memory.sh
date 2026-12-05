#!/bin/bash
#         BANC DE TORTURE DE MEMORY (HORS SYSTEME)
#         USAGE : scripts/essai_memory.sh [NB_GRAINES] [ITERATIONS] [TAILLE_ZONE_KO]
#         CONSTRUIT essai_memory (ADA 2012 POUR LE BANC ; MEMORY TEL QU'IL EST DANS LE SYSTEME), PUIS LE LANCE SUR
#         LES GRAINES 1 .. NB_GRAINES. CODE DE SORTIE 0 SI TOUTES PASSENT.

cd $(dirname $0)/..
NB=${1:-50}; IT=${2:-4000}; KO=${3:-64}
mkdir -p build_essai_memory
( cd build_essai_memory && gnatmake -q -g -gnat2012 -gnatws \
    -aI../src/essais -aI../src -aI../src/api -aI../src/api_bdy -aI../src/impl_sys -aI../src/hide -aI../src/x86_64_linux \
    ../src/essais/essai_memory.adb -o ../essai_memory ) || exit 3
ECHECS=0
for G in $(seq 1 $NB); do
  if ! ./essai_memory $G $IT $KO > /tmp/essai_memory_$G.txt 2>&1; then
    ECHECS=$((ECHECS+1)); head -3 /tmp/essai_memory_$G.txt | cut -c1-300
  fi
done
echo "$NB graines, $IT operations, zone de $KO Ko : $ECHECS echec(s)"
[ $ECHECS = 0 ]
