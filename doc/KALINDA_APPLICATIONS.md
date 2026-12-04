# Écrire une application pour KALINDA, la poser, lui donner des documents

Mode d'emploi pour la cible X11 sous Linux, état du lot 4c.

## Ce qu'est une application

Une application est une **procédure principale Ada 83 sans paramètre**, compilée hors de KALINDA en bibliothèque partagée de l'hôte (`libnom.so`). Sur un volume KALINDA, elle est représentée par un fichier de type `APPL` à deux parties :

- sa **partie données** contient le chemin absolu de la bibliothèque sur l'hôte ;
- sa **partie ressources** (`#Nom`) contient la ressource `'SIZE'` −1, qui donne la taille de sa zone mémoire, et, si on lui en donne, ses icônes (`'ICON'`) et sa liasse (`'BNDL'` 128), qui dit quelle icône montrer pour chaque type de fichier.

Un double-clic sur le fichier la lance (Segment Loader). Elle a alors sa tâche Ada, sa zone, ses globales et son fichier de ressources courant (`#Nom`). Le Bureau attend qu'elle se termine. La bibliothèque est chargée à chaque lancement et déchargée à la fin. **Rien ne survit d'un lancement à l'autre** : les variables de ses paquetages repartent de leur valeur initiale.

## 1. Écrire

Le source se place dans `src/appli/nom.adb`, avec ses éventuels paquetages dans le même répertoire. Bonjour (`src/appli/bonjour.adb`) sert de modèle.

- **Unités visibles** : seulement l'interface de KALINDA, `src/api` (`TYPES`, `MEMORY`, `KALINDA` et ses paquetages `DRAW`, `WINDOWS`, `EVENTS`, `FILES`, `RESOURCES`, `DIALOGS`, `SEGMENT_LOADER`…). Les appels passent par les tables du système déjà chargé. Évite `TEXT_IO`, qui écrit sur la console de l'hôte : ce n'est utile que pour une trace de mise au point.
- **Structure** : créer une fenêtre (`NEW_WINDOW`, `SET_PORT( PORT_OF( W ) )`), puis boucler sur `GET_NEXT_EVENT`. Il faut traiter `UPDATE_EVENT` de ses propres fenêtres (`BEGIN_UPDATE`, dessin, `END_UPDATE`) et les clics (`FIND_WINDOW`). Les mises à jour des fenêtres du Bureau attendent le retour au Bureau.
- **Fin** : par retour de la procédure, ou par `SEGMENT_LOADER.EXIT_TO_SHELL` de n'importe où. Une exception non traitée termine aussi l'application, et le Bureau affiche une alerte. Les fenêtres oubliées sont retirées par le Segment Loader.
- **Documents reçus** : au démarrage, appeler `COUNT_APP_FILES( MESSAGE, N )`, puis pour I de 1 à N `GET_APP_FILES( I, DOC )`. Le document s'ouvre avec `FILES.OPEN( F, IN_FILE, ":" & nom, "", DOC.F_FOLDER )`. Une fois traité, appeler `CLR_APP_FILES( I )`.
- **Ouvrir ou imprimer** : `MESSAGE` vaut `APP_OPEN` (double-clic, ou documents lâchés sur l'application) ou `APP_PRINT` (Imprimer du Bureau). Pour `APP_PRINT`, l'application imprime ses documents et se termine sans attendre l'utilisateur, comme sur le Macintosh. Il n'y a pas encore de gestionnaire d'impression : Bonjour montre deux secondes ce qu'il imprimerait.
- **Accents** : les sources restent en ASCII. Les lettres accentuées s'écrivent avec les constantes de `TYPES` (`E_AIGU`, `E_GRAVE`, `E_CIRC`, `O_CIRC`…).

## 2. Construire

```
./make_appli_x86_64_X11.sh nom          # produit appli_x86_64_X11/libnom.so
```

Le script compile l'application avec `src/api`, `src/api_bdy` et la version application de l'implantation (`src/impl_appl`), jamais avec le système. Il n'a pas besoin que le système soit construit.

## 3. Poser l'application sur un volume

La pose écrit dans un volume **brut** (le fichier `FA`, pas `FA.xz`), et **KALINDA ne doit pas tourner sur ce volume** pendant ce temps.

```
xz -dc FA.xz > FA                       # une copie de travail, si besoin
scripts/pose_appli.sh FA Nom appli_x86_64_X11/libnom.so CRE8 256 \
        src/appli/nom.pbm TEXT src/appli/nom_texte.pbm
```

Les arguments sont dans l'ordre :
- le volume ;
- le nom dans KALINDA (30 caractères au plus, la partie ressources ajoutant `#`) ;
- la bibliothèque ;
- le **créateur**, 4 caractères propres à l'application ;
- la **taille de zone en Ko**, 384 par défaut ;
- facultatif : l'**icône de l'application**, puis un couple **type icône** par type de document.

Les icônes sont des PBM 32 × 32, en texte (P1, ce que sort GIMP en « ASCII ») ou en binaire (P4). Le masque est calculé : c'est la silhouette pleine de l'icône, tout ce qui n'est pas atteint depuis le bord en passant par du blanc. Le contour doit donc être fermé. `scripts/icone_pbm.py icone.pbm` montre ce que la pose en tire. Pour un masque dessiné à part, `icone_pbm.py icone.pbm masque.pbm` le prend tel quel ; `pose_appli.sh` ne le propose pas encore.

La pose a besoin d'un écran X : elle prend Xvfb s'il est installé, sinon l'écran de la session.

- **Reposer sous le même nom** remplace l'application : le fichier et sa partie ressources sont recréés.
- **Après une reconstruction de la bibliothèque**, il n'y a rien à reposer, car le fichier ne contient que son chemin. Le lancement suivant prend la nouvelle version, même sans quitter KALINDA.
- La taille est prise telle quelle comme taille souhaitée et taille minimale. S'il ne reste pas assez de mémoire, le lancement est refusé.

## 4. Poser des documents

```
scripts/pose_document.sh FA Lettre TEXT CRE8 "Une ligne de texte."
```

Les arguments sont : le volume, le nom, le **type** (4 caractères), le **créateur** et le texte. Le document contient cette ligne.

- Son créateur désigne l'application qui l'ouvrira. Un double-clic sur le document cherche, sur les volumes montés, une application `APPL` de même créateur, la lance et lui transmet le document. Plusieurs documents sélectionnés de même créateur partent ensemble.
- Si aucune application ne porte ce créateur, une alerte le signale.
- Lire les informations affiche « Document *application* » pour un document. Pour une application, elle affiche la taille mémoire dans un champ **modifiable** : la nouvelle taille, en Ko, est écrite dans `'SIZE'` à la fermeture de la fenêtre.
- **Imprimer** (menu Fichier) envoie les documents sélectionnés à leur application avec `APP_PRINT`.
- Des documents **lâchés sur l'icône d'une application** la lancent avec eux, quel que soit leur créateur.

## 5. Les icônes : le fichier Desktop

Quand le Bureau voit pour la première fois une application qui a une liasse, il en copie les icônes et la liasse dans le fichier `Desktop` de son volume, puis la marque. C'est le cas à l'ouverture de son dossier, ou quand il la cherche pour ouvrir un document. Ses icônes et celles de ses documents viennent ensuite du `Desktop`, même si l'application est rangée ailleurs.

Une application reposée, ou copiée sur un autre volume, est enregistrée de nouveau, et sa liasse remplace l'ancienne. Un document dont l'application n'a jamais été vue sur son volume garde l'icône générique. Le Macintosh faisait de même.

## 6. Copier, ranger, renommer dans KALINDA

Les opérations du Bureau traitent les deux parties d'un fichier, la partie données et la partie ressources `#Nom` :
- copier (tirer vers un autre volume, Dupliquer) ;
- ranger dans un dossier, jeter à la Corbeille, poser sur le bureau ;
- renommer ;
- vider la Corbeille.

Le type, le créateur et la taille mémoire suivent. Une copie d'application désigne **la même bibliothèque** de l'hôte. Une copie de document s'ouvre avec la même application.

## Limites actuelles

- Une seule application à la fois : le Bureau attend sa fin.
- Le fichier d'une application ne contient qu'un chemin de l'hôte : un volume emporté sur une autre machine ne lance rien si la bibliothèque n'y est pas au même endroit.
- Le `Desktop` n'est écrit sur le disque qu'à l'éjection du volume ou à l'arrêt par le menu. Si KALINDA est interrompu autrement, les liasses enregistrées pendant la session sont perdues, mais les applications restent marquées comme enregistrées. Il faut alors les reposer.
- Le Bureau cherche une application en parcourant les catalogues des volumes : le `Desktop` ne note pas encore où elles sont.
