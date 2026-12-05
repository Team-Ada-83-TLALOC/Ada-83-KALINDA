rm FA

./make_x86_64_linux_X11.sh

echo "CREER LE FA\n"

./systeme_x86_64_X11

./make_appli_x86_64_X11.sh bonjour
./make_appli_x86_64_X11.sh horloge
./make_appli_x86_64_X11.sh dossiers

scripts/pose_appli.sh FA Bonjour appli_x86_64_X11/libbonjour.so BJOR 256 src/appli/bonjour.pbm TEXT src/appli/bonjour_texte.pbm
scripts/pose_appli.sh FA Horloge appli_x86_64_X11/libhorloge.so HORL 64 src/appli/horloge.pbm
scripts/pose_appli.sh FA Dossiers appli_x86_64_X11/libdossiers.so DOSS 256

./systeme_x86_64_X11
