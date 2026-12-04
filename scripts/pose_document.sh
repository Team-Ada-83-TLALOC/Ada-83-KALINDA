#!/bin/bash
#         POSE_DOCUMENT.SH  POSE D'UN DOCUMENT SUR UN VOLUME KALINDA (LOT 4B)
#
#         USAGE       scripts/pose_document.sh VOLUME NOM TYPE CREATEUR TEXTE
#                     ex. scripts/pose_document.sh FA Lettre TEXT BJOR "Bonjour de la lettre"
#         LE DOCUMENT CONTIENT LA LIGNE TEXTE ; SON CREATEUR DESIGNE L'APPLICATION QUE LE BUREAU LANCERA POUR L'OUVRIR.

exec "$(dirname "$0")/pose_appli.sh" --document "$@"
