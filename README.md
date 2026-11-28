# Renommer ses ISO PS2 avec leur ID

Un petit script qui lit l'identifiant de chaque jeu PS2 directement dans son ISO et l'ajoute au nom du fichier :

```
Mon Jeu.iso   →   Mon Jeu [SLUS-20370].iso
```

**Télécharger :** https://lu-ghb.github.io/Afficher-ID-des-jeux-PS2/

- Pour **Windows** : un fichier `.bat`
- Pour **macOS** : un fichier `.command`
- Rien à installer, aucun droit administrateur, aucun ISO à monter.

---

## Ce que fait le script

1. Il cherche dans chaque `.iso` du dossier la ligne `BOOT2 = cdrom0:\SLUS_203.70;1` du fichier `SYSTEM.CNF`.
2. Il met l'identifiant en forme : `SLUS_203.70` devient `SLUS-20370`.
3. Il renomme le fichier : `Nom [SLUS-20370].iso`.

**Il ne modifie jamais le contenu de l'ISO, ne supprime rien et n'écrase rien.** Il ne fait que renommer.

Si un nom contient déjà un identifiant du type `[SLUS-20370]`, le fichier est ignoré. Tu peux donc relancer le script sans risque.

---

## Windows

1. Télécharge **`[PS2] ID dans le nom.bat`** depuis la [page de téléchargement](https://lu-ghb.github.io/Afficher-ID-des-jeux-PS2/).
2. Place-le **dans le dossier qui contient tes `.iso`** (il ne regarde pas les sous-dossiers).
3. Double-clique dessus et attends le résumé, puis appuie sur une touche pour fermer.

**Si Windows bloque le fichier :**
- Chrome : dans la liste des téléchargements, clique sur **Conserver**.
- SmartScreen (« Windows a protégé votre ordinateur ») : clique sur **Informations complémentaires**, puis **Exécuter quand même**.

Ces avertissements sont normaux pour un `.bat`. Tu peux lire le contenu du script avant de le lancer : clic droit → **Modifier**.

---

## macOS

1. Télécharge **`[PS2] ID dans le nom.command`** depuis la [page de téléchargement](https://lu-ghb.github.io/Afficher-ID-des-jeux-PS2/).
2. Place-le **dans le dossier qui contient tes `.iso`**.
3. Ouvre l'application **Terminal**.
4. Tape `bash` puis **un espace** (sans guillemets).
5. Glisse le fichier `.command` dans la fenêtre Terminal, puis appuie sur **Entrée**.
6. Attends le résumé, puis appuie sur une touche pour fermer.

Cette méthode évite les blocages de macOS sur les fichiers téléchargés : pas besoin de clic droit, de réglages de sécurité ni de zip.

---

## Comprendre les messages

| Message | Signification |
|---------|---------------|
| `[OK]` | Le fichier a été renommé. |
| `[IGNORE]` | Le nom contient déjà un identifiant, rien n'a été fait. |
| `[ERREUR] … identifiant introuvable` | Ce n'est pas un ISO PS2 (jeu PS1 par exemple), ou son format est inhabituel. |
| `[ERREUR] … le fichier cible existe déjà` | Un fichier avec le nouveau nom existe déjà (doublon). Rien n'est écrasé. |
| `[ERREUR] … renommage impossible` | Le fichier est utilisé par un autre programme, ou l'accès est refusé. Ferme ce programme et relance. |

---

## Questions fréquentes

**Ça marche avec les jeux PS1 ?**
Non. Seuls les ISO PS2 sont reconnus, les autres affichent une erreur.

**Et avec `.bin`/`.cue`, `.chd`, `.cso` ou `.zip` ?**
Non, uniquement les fichiers `.iso` non compressés.

**C'est long avec un gros ISO.**
C'est normal : le script lit le fichier pour trouver l'identifiant. Compte quelques secondes, parfois plus pour un DVD complet.

**Je me suis trompé, comment annuler ?**
Retire simplement ` [XXXX-00000]` du nom du fichier. Le contenu de l'ISO n'a pas été touché.

---

## Compatibilité

- **Windows** 10 et 11
- **macOS** : n'importe quelle version récente, avec les outils fournis par le système (aucune installation)
