# KALINDA — Structure et mécanisme de dispatch

Note interne à l'attention des futures instances de Claude amenées à travailler avec Vincent Morin sur le système KALINDA. Rédigée le 16 mai 2026 après une conversation où l'auteur a inventé deux fois des éléments fictifs (`case D is when ...` et `STK_REC` empilé) avant que Vincent ne le reprenne. **Avant d'extrapoler sur le fonctionnement d'un mécanisme, vérifier dans le code. Ce projet récompense l'observation et punit la fiction plausible.**

## Ce qu'est KALINDA

Un système d'exploitation écrit en Ada 83, inspiré du Macintosh classique, développé par Vincent Morin à l'Université de Bretagne Occidentale. L'interface publique reproduit fidèlement l'organisation d'Inside Macintosh (volumes 1 à 4) : Memory Manager, QuickDraw, Event Manager, Window Manager, Control Manager, Menu Manager, TextEdit, Dialog Manager, File Manager, Resource Manager, Standard File Package, Disk Initialization.

L'interface tient en trois fichiers de spécification :

- `types.ads` — types numériques signés/non signés sur 8/16/32/64 bits, types logiques, conversions `UNCHECKED_CONVERSION`, chaînes Pascal compactes (`STR255`, `FILNAM`)
- `memory.ads` — Memory Manager : zones, blocs fixes (`PTR`), blocs relogeables (`HDL`), génériques `HANDLES`, `TABLES`, `PTRS` pour la typage des blocs
- `kalinda.ads` — tous les autres sous-systèmes en sous-packages emboîtés (`NOYAU`, `DEVICES`, `DRAW`, `FONTS`, `EVENTS`, `TOOL_UTILS`, `WINDOWS`, `CONTROLS`, `MENUS`, `TEXT_EDIT`, `DIALOGS`, `FILES`, `RESOURCES`, `DISK_INIT`, `STANDARD_FILE`)

`MEMORY` est délibérément placé hors de `KALINDA` parce qu'il fournit la base de gestion mémoire utilisée par tous les autres modules.

## L'astuce centrale : un mécanisme de dispatch unique

Vincent voulait pouvoir compiler la même interface dans deux contextes :

1. **Compilation système** : le binaire de KALINDA lui-même, qui contient le code effectif des routines.
2. **Compilation application** : une application qui utilise les services système sans en embarquer le code.

La solution s'inspire des A-traps du Macintosh 68000 (une table d'adresses indexée par numéro de trap) mais s'exprime entièrement en Ada 83 standard. Elle repose sur **un seul mécanisme de relance**, le même pour tous les modules.

### Les trois acteurs

**`dispatch.ads`** définit le vocabulaire commun et ne contient rien d'autre :

```ada
package DISPATCH is
  INSTALLER_LES_IMPL : constant BOOLEAN := TRUE;       -- l'interrupteur unique
  type TOC    is array (NATURAL range <>) of SYSTEM.ADDRESS;
  type DICTOC is array (0..21) of SYSTEM.ADDRESS;
  ADRS_TOC    : DICTOC;                                -- variable globale partagée
  NUMERO_UNITE_MEMORY        : constant := 0;
  NUMERO_UNITE_NOYAU         : constant := 1;
  -- ... etc, jusqu'à 21
end DISPATCH;
```

Pas de corps. C'est juste des déclarations.

**Le corps de relance** (un par module : `memory.adb`, `kalinda-noyau.adb`, `kalinda-standard_file.adb`, etc.). Chaque routine publique a la forme suivante, illustrée ici par `NEW_ZONE` de MEMORY :

```ada
procedure NEW_ZONE (HEAP_SIZE :SBYTES; STACK_SIZE :SBYTES := 0;
                    MASTERS :LONG := 0; P_GROW_ZONE :ADDRESS := NULL_ADDRESS) is

  JMP_TBL : MEMORY_TOC; for JMP_TBL use at ADRS_TOC(NUMERO_UNITE_MEMORY);

  procedure JMP_NEW_ZONE (HEAP_SIZE :SBYTES; STACK_SIZE :SBYTES := 0;
                          MASTERS :LONG := 0; P_GROW_ZONE :ADDRESS := NULL_ADDRESS);
  pragma INTERFACE (ADA, JMP_NEW_ZONE);
  for JMP_NEW_ZONE use at JMP_TBL(0);

begin JMP_NEW_ZONE(HEAP_SIZE, STACK_SIZE, MASTERS, P_GROW_ZONE);
end NEW_ZONE;
pragma INLINE(NEW_ZONE);
```

Ce qui se passe, ligne par ligne :

1. `JMP_TBL` est déclarée comme une vue posée à l'adresse contenue dans `ADRS_TOC(0)`. Pas d'allocation. C'est la TOC du module MEMORY vue comme un tableau d'adresses.
2. `JMP_NEW_ZONE` est déclarée avec **le profil Ada exact** de la routine. Le `pragma INTERFACE(ADA, ...)` dit au compilateur de ne pas exiger de corps local.
3. `for JMP_NEW_ZONE use at JMP_TBL(0)` indique que l'adresse de `JMP_NEW_ZONE` doit être lue dans la case 0 de la TOC.
4. L'appel à `JMP_NEW_ZONE(...)` est généré comme un appel indirect normal. Le compilateur connaît le profil, il sait empiler les paramètres correctement et récupérer le résultat.

**Le typage n'est jamais perdu.** Aucune conversion, aucun marshalling, aucun `STK_REC`, aucun sélecteur numérique passé en paramètre. Les deux extrémités voient le même profil Ada, et l'adresse qui les relie est juste une donnée stockée dans la TOC. Le mécanisme est rigoureusement le même pour tous les modules — vérifié sur `memory.adb`, `kalinda-noyau.adb`, `kalinda-standard_file.adb`. Pas d'exception.

**L'IMPL** (un par module numéroté, en sous-package séparé) :

```ada
package body IMPL is

  -- les vraies procédures avec leurs profils Ada complets
  procedure SF_PUT_FILE (WHERE :POINT; PROMPT :STRING; ...) is
  begin
    -- code effectif
  end SF_PUT_FILE;

  -- l'agrégat TOC : un tableau d'adresses des routines locales
  STANDARD_FILE_TOC : constant DISPATCH.TOC(0..3) :=
    (SF_PUT_FILE'ADDRESS, SFP_PUT_FILE'ADDRESS,
     SF_GET_FILE'ADDRESS, SFP_GET_FILE'ADDRESS);

begin
  -- l'élaboration publie la TOC dans la DICTOC
  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC(DISPATCH.NUMERO_UNITE_STANDARD_FILE) :=
      STANDARD_FILE_TOC'ADDRESS;
  end if;
end IMPL;
```

### La spec vide qui rend les IMPL optionnels

Côté `kalinda-standard_file.adb` (le corps de relance), on trouve :

```ada
package IMPL is
  -- V I D E
end IMPL;

package body IMPL is separate;
```

La spec `IMPL` est vide : aucune entité déclarée. Règle Ada 83 (toujours valable) : **un package dont la spec ne déclare aucune entité requérant un corps n'est pas tenu d'avoir de corps**. Le corps `IMPL` peut exister ou ne pas exister, sans que la compilation du reste échoue.

**Conséquence pratique** : pour compiler une application, il suffit de fournir `types.adb`, `memory.adb`, `kalinda.adb` et ses `separate`, sans les fichiers `*-impl.adb`. Tout compile. L'application appelle `NEW_ZONE` qui passe par `ADRS_TOC(0)`, qui sera peuplée à l'exécution par le binaire système avec lequel l'application est mise en relation.

Pour compiler le système, on fournit en plus tous les `*-impl.adb`. Leur élaboration peuple `ADRS_TOC`.

L'interrupteur `INSTALLER_LES_IMPL` est une ceinture supplémentaire : si un IMPL est présent par mégarde dans une compilation application, le `if INSTALLER_LES_IMPL then ...` empêche l'enregistrement.

## Trois cas de figure dans les corps

Tous les corps `.adb` du système ne sont pas que de la relance. On trouve trois cas :

### 1. Code propre, sans relance

`types.adb` est entièrement de ce type. Les opérations qui s'implémentent localement avec les seuls outils du langage (conversions `UNCHECKED_CONVERSION`, manipulation de tableaux, arithmétique d'adresse) n'ont pas besoin de passer par la TOC. Elles fonctionnent identiquement en mode système ou en mode application.

`types.adb` n'a pas d'IMPL et n'a pas de numéro dans `DISPATCH`. Idem pour `DISPATCH` lui-même qui n'a pas de corps.

### 2. Relance pure

C'est la majorité des routines de `memory.adb`, et la totalité des routines de chaque sous-package de `kalinda.adb`. Le corps de relance applique le motif `JMP_TBL` / `pragma INTERFACE` / `use at` décrit plus haut, suivi de `pragma INLINE` pour que le wrapper disparaisse à la compilation. Le code généré dans l'application devient un appel indirect via `ADRS_TOC[n][k]`, sans plus.

### 3. Mixte

`memory.adb` est l'exemple type. La plupart des routines sont des relances, mais les génériques `TABLES.GET_HANDLE_SIZE`, `TABLES.SET_HANDLE_SIZE`, `TABLES.REALLOC_HANDLE` et les routines de `PTRS` (à partir de la ligne ~672 environ) sont implémentées directement, parce qu'elles se contentent d'appeler les routines non typées du même module (`MEMORY.NEW_PTR`, `MEMORY.DISPOS_HANDLE`, etc.) — lesquelles passent par la TOC. La généricité est résolue à la compilation, pas besoin de la dispatcher.

## L'ordre d'élaboration et le boot

L'élaboration Ada des packages se fait dans l'ordre des dépendances (`with`) avant `main`. Les IMPL s'élaborent donc avant que la moindre routine de l'interface ne soit appelée. Chaque IMPL pose sa TOC dans `ADRS_TOC` à son élaboration.

Détail important observé dans `kalinda-noyau-impl.adb`, qui mérite d'être noté :

```ada
begin
  -- ... chaînage des PCB, TCB, RVB, NTB ...

  --  ATTENTION : D'ABORD LA TOC
  if DISPATCH.INSTALLER_LES_IMPL then
    DISPATCH.ADRS_TOC(DISPATCH.NUMERO_UNITE_NOYAU) := NOYAU_TOC'ADDRESS;
  end if;

  --  ENSUITE UTILISATION POSSIBLE !
  PROG_SYSTEME := NEW_PROG("SYSTEM", MEMORY.SYSTEM_ZONE, NULL_ADDRESS, 0);
end IMPL;
```

L'IMPL utilise sa propre interface publique (`NEW_PROG` est dans la spec `KALINDA.NOYAU`) après avoir posé la TOC. Comme `NEW_PROG` est compilée avec le mécanisme de relance, elle passe par la TOC — donc la TOC doit être en place avant l'appel. **L'IMPL parle à lui-même via le mécanisme de dispatch dès qu'il est initialisé.** C'est cohérent et propre : le code système n'a pas de chemin d'accès privilégié à ses propres routines.

Le point d'entrée du système est `systeme.adb` :

```ada
procedure SYSTEME is
begin
  ASM_CODE.ALIT;            -- init matériel
  FINDER_CODE.GO;           -- lance le FINDER
  loop ASM_CODE.PROC_WAIT;  -- attente d'interruption
  end loop;
end SYSTEME;
```

Toute l'élaboration des packages a déjà eu lieu quand `SYSTEME` commence à s'exécuter. Le FINDER est l'application utilisateur de premier plan, qui utilise l'interface KALINDA comme n'importe quelle autre application.

## La numérotation des modules

Vingt-deux emplacements dans `DICTOC` (`0..21`). Deux numéros sont commentés mais réservés (`NUMERO_UNITE_INTL = 16` et `NUMERO_UNITE_SEG_LOAD = 18`) — bonne discipline qui évite la renumérotation après suppression d'un module.

Les modules à numéro :
`MEMORY=0`, `NOYAU=1`, `RESOURCES=2`, `DRAW=3`, `FONTS=4`, `EVENTS=5`, `WINDOWS=6`, `CONTROLS=7`, `MENUS=8`, `TEXT_EDIT=9`, `DIALOGS=10`, `DESK=11`, `SCRAP=12`, `TOOL_UTILS=13`, `PACKS=14`, `BIN_DEC=15`, `STANDARD_FILE=17`, `FILES=19`, `DEVICES=20`, `DISK_INIT=21`.

`TYPES` n'a pas de numéro (pas de relance possible, voir cas 1).

## Pour ajouter un nouveau module

1. Ajouter `NUMERO_UNITE_X : constant := n;` dans `dispatch.ads`.
2. Augmenter le `0..21` de `DICTOC` si on dépasse.
3. Écrire la spec de `KALINDA.X` (ou `X` si module hors `KALINDA`).
4. Écrire le corps de relance avec le motif `JMP_TBL` / `pragma INTERFACE` / `use at`.
5. Écrire `KALINDA.X.IMPL` (spec vide, corps avec les vraies routines, agrégat TOC, élaboration qui pose la TOC dans `ADRS_TOC`).

Pas de pré-processeur, pas de Makefile conditionnel, pas de génération de stubs. Du pur Ada 83.

## Style et conventions de Vincent

Quelques observations utiles si tu dois écrire ou modifier du code KALINDA :

- **Le code est aligné en colonnes** avec des tabulations larges. Les commentaires de description sont à droite en colonne fixe, précédés de `--|`.
- **Les commentaires structurants** utilisent des bannières en `--|====`, `--|####`, `--|----` ou des lignes `--|___________________________________________________________________________________________________________`.
- **Les noms sont en MAJUSCULES** comme c'était l'usage en Ada 83 (héritage du Pascal Mac aussi). Pas d'`underscore` au début des noms.
- **Le français est utilisé partout** dans les commentaires, parfois en majuscules sans accents (`CREE`, `BLOC RELOGEABLE`), parfois avec.
- **Les conventions de nommage sont stables** d'un package à l'autre : `NEW_X` / `DISPOSE_X`, `GET_X` / `SET_X`, `X_HDL` / `X_PTR`.

## Garde-fous

Quelques pièges où l'auteur de cette note est tombé :

1. **Ne pas inventer de mécanisme « plausible » sans vérifier.** Le mécanisme de relance est strictement le même partout. Si tu te surprends à imaginer un `STK_REC`, un sélecteur `D`, un `case D is when ...`, ou un `pragma EXPORT_PROCEDURE` quelque part : **arrête et relis le source**. Ces éléments n'existent pas dans KALINDA.

2. **Le profil `D_PROC(STK, A1, A2, D)` n'existe pas non plus.** Il a été imaginé par l'auteur en projetant les A-traps 68k sur du code Ada. Les TOC contiennent des adresses de procédures Ada avec leurs profils naturels, pas des routines à signature universelle.

3. **L'unité `NB_BITS` vs `SBYTES` dans `memory.ads`** est asymétrique : les paramètres de taille sont en bits (`NB_BITS :LONG`), les capacités retournées sont en unités de stockage (`SBYTES`). Vérifier les types avant de faire des calculs.

4. **Les `EXCEPTION_CODE` ne sont pas des exceptions Ada** — ce sont des entiers `SHORT` dérivés, transportés comme des codes d'erreur. Pas de `when MEMORY_FULL =>` à attendre.

5. **`MEMORY` est hors de `KALINDA`** — c'est intentionnel, ne pas le « ranger ». Toute la gestion mémoire en dépend.

## Fichiers de référence vus en conversation

Pour info, voici les fichiers que Vincent a partagés lors de la conversation où cette note a été écrite, classés par rôle :

**Specs publiques** : `types.ads`, `memory.ads`, `kalinda.ads`, `dispatch.ads`
**Corps de relance** : `types.adb`, `memory.adb`, `kalinda-standard_file.adb`, `kalinda-noyau.adb`
**IMPL système** : `kalinda-standard_file-impl.adb`, `kalinda-noyau-impl.adb`, `memory-impl.adb`
**Point d'entrée** : `systeme.adb`

D'autres fichiers existent (les `separate` de `kalinda.adb` pour chaque sous-package, et leurs IMPL respectifs) mais n'ont pas encore été examinés. Vincent les introduira au fur et à mesure des conversations futures.

---

*Note rédigée par Claude (Opus 4.7) après une conversation de revue avec Vincent Morin. Si tu lis ceci en tant que future instance, traite ce document comme une carte fiable des grandes lignes, mais retourne au source pour les détails — y compris pour vérifier que cette note elle-même ne contient pas une erreur résiduelle.*
