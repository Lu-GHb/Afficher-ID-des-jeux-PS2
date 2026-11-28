#!/bin/bash
# ======================================================================
#  Renommage des ISO PS2 (macOS) : ajoute [SERIAL] lu dans SYSTEM.CNF
#
#  A placer dans le dossier des ISO, puis double-clic.
#  Utilise uniquement des outils fournis avec macOS (bash, grep).
#  Aucune installation, aucun Python, aucun logiciel tiers.
#
#  Methode : grep (mode binaire) cherche la ligne
#     BOOT2 = cdrom0:\SLUS_203.70;1
#  directement dans le contenu de l'ISO, puis le fichier est renomme :
#     Nom.iso  ->  Nom [SLUS-20370].iso
# ======================================================================

cd "$(dirname "$0")" || { echo "[ERREUR] Impossible d'acceder au dossier du script."; read -n 1 -s -r -p "Appuyez sur une touche..."; exit 1; }

# Les ISO sont listes une seule fois avant tout renommage
shopt -s nullglob nocaseglob
files=(*.iso)
shopt -u nocaseglob

nOK=0
nIGN=0
nERR=0

echo
echo "==================== Renommage des ISO PS2 ===================="
echo "  Dossier : $PWD"
echo "  (la lecture d'un gros ISO peut prendre quelques secondes)"
echo

for f in "${files[@]}"; do
    [ -f "$f" ] || continue

    # 1) Deja un identifiant [XXXX-00000] dans le nom ?
    if [[ "$f" =~ \[[A-Z]{4}-[0-9]{5}\] ]]; then
        printf '[IGNORE] %s (identifiant deja present)\n' "$f"
        nIGN=$((nIGN + 1))
        continue
    fi

    if [ ! -r "$f" ]; then
        printf '[ERREUR] %s : lecture du fichier impossible\n' "$f"
        nERR=$((nERR + 1))
        continue
    fi

    # 2) Recherche de la ligne BOOT2 dans le binaire de l'ISO
    match=$(LC_ALL=C grep -a -o -m1 -E 'BOOT2 *= *cdrom0:\\*[A-Z]{4}_[0-9]{3}\.[0-9]{2}' -- "$f" 2>/dev/null | head -n 1)
    serial=$(printf '%s' "$match" | LC_ALL=C grep -a -o -E '[A-Z]{4}_[0-9]{3}\.[0-9]{2}' | head -n 1)

    if [ -z "$serial" ]; then
        printf '[ERREUR] %s : identifiant introuvable dans SYSTEM.CNF (ISO non PS2, jeu PS1 ou format inhabituel)\n' "$f"
        nERR=$((nERR + 1))
        continue
    fi

    # SLUS_203.70 -> SLUS-20370
    id="${serial/_/-}"
    id="${id/./}"

    # 3) Renommage (jamais d'ecrasement)
    base="${f%.*}"
    ext="${f##*.}"
    new="$base [$id].$ext"

    if [ -e "$new" ]; then
        printf '[ERREUR] %s : le fichier cible existe deja (non ecrase)\n' "$f"
        nERR=$((nERR + 1))
        continue
    fi

    if mv -n -- "$f" "$new" 2>/dev/null && [ -e "$new" ] && [ ! -e "$f" ]; then
        printf '[OK] %s => %s\n' "$f" "$new"
        nOK=$((nOK + 1))
    else
        printf '[ERREUR] %s : renommage impossible (fichier utilise ou acces refuse)\n' "$f"
        nERR=$((nERR + 1))
    fi
done

echo
echo "========================== RESUME =========================="
echo "  Renommes ...... [OK]      : $nOK"
echo "  Ignores ....... [IGNORE]  : $nIGN"
echo "  Erreurs ....... [ERREUR]  : $nERR"
echo "============================================================"
echo
read -n 1 -s -r -p "Appuyez sur une touche pour fermer cette fenetre..."
echo
exit 0
