# Prisme

[Read in English](README.md)

Un petit environnement de bureau pour **Arch Linux** : la navigation de **Hyprland**, une interface entièrement écrite en **Quickshell**, et tout ce qu'il faut pour se servir d'un PC au quotidien sans passer par le terminal. Il est pensé d'abord pour un portable convertible, et marche aussi sur un PC fixe.

> **Projet en cours de développement.** Il est utilisable au quotidien, mais il reste des bugs et certaines parties peuvent changer.

![Bureau](docs/screenshots/desktop.webp)

## Pourquoi ce projet

La navigation de Hyprland est très agréable, mais il faut souvent tout assembler soi-même pour obtenir un bureau complet. C'est encore plus vrai sur un PC convertible : clavier tactile, rotation de l'écran et mode tablette manquent sur la plupart des bureaux Linux.

Prisme réunit tout cela dans un seul environnement, avec trois objectifs :

- **facile à installer et à maintenir** : un seul script, et les mises à jour depuis la barre ;
- **fonctionnel avant d'être décoratif** : ce qui peut être automatisé l'est ;
- **personnalisable** : réglages complets, raccourcis modifiables et scripts propres à chaque PC.

Le code a été écrit en grande partie avec l'aide de l'IA. Le développement et les essais se font sur un **ASUS Zenbook Flip OLED (UX363EA)** et dans de nombreuses VM.

## Installation

Il faut un Arch Linux déjà installé, une connexion internet et un compte qui peut utiliser `sudo`.

```sh
curl -fsSL https://raw.githubusercontent.com/BKNadir/prisme/main/bootstrap.sh | bash
```

Ou depuis le dépôt :

```sh
git clone https://github.com/BKNadir/prisme.git ~/dotfiles
~/dotfiles/install.sh
```

Le script s'occupe du reste. Ses questions viennent en premier ; une fois tes choix faits, il demande le mot de passe et continue seul jusqu'à la fin :

1. il demande si tu veux l'**écran de connexion de Prisme** ou garder le tien ;
2. il demande quels logiciels ajouter (navigateur, bureautique, discussion, jeux, VPN…) ; rien n'est ajouté sans être choisi, et ce qui est déjà installé est indiqué ;
3. il installe le pilote de la carte graphique détectée ;
4. il met en place le bureau et l'animation de démarrage ;
5. il garde une copie de tes anciens réglages dans `~/.dotfiles-backup-…`.

**Redémarre** à la fin, connecte-toi, et le bureau s'ouvre. Si tu as gardé ton écran de connexion, choisis Hyprland dans sa liste. Sans aucun écran de connexion, connecte-toi dans la console et tape `start-hyprland`.

Pour changer d'avis sur l'écran de connexion, relance `install.sh` : il repose la question. Il demande aussi si tu veux le **terminal personnalisé Prisme** (bandeau fastfetch et bulles oh-my-posh aux couleurs du thème) : l'ancien `~/.zshrc` est sauvegardé dans `~/.dotfiles-backup-…` avant d'être remplacé, puis il n'est plus modifié, sauf si tu relances `install.sh`.

```sh
~/dotfiles/install.sh --apps   # choisir d'autres logiciels plus tard
~/dotfiles/install.sh --gpu    # voir les pilotes prévus, sans rien installer
```

### Mettre à jour

L'icône des mises à jour, dans la barre, met aussi à jour Prisme lui-même, directement depuis ce dépôt. Dans un terminal :

```sh
prisme update
```

- Tes réglages sont gardés, et les fichiers que tu as modifiés aussi : si toi et la nouvelle version avez changé les mêmes lignes, rien n'est mis à jour et le fichier est indiqué.
- Les nouveaux paquets et les fichiers du système sont gérés aussi. Le mot de passe n'est demandé que s'il y en a, avant tout changement.
- Seul ce qui a changé est téléchargé, et ce qui a servi à compiler un programme est supprimé une fois qu'il est installé.
- `prisme check` dit s'il y a une nouvelle version, `prisme version` donne la tienne.

Installé avant le 25 décembre 2026 ? Fais-le à la main une dernière fois : `cd ~/dotfiles && git pull && ./install.sh --links`.

Passé de simple-arch à Prisme le 29 décembre 2026 ? Une dernière fois à la main : `cd ~/dotfiles && git pull && ./install.sh --links && sudo ./install.sh --refresh-system greeter rename`.

### Sur Debian et Ubuntu

Le script fonctionne avec **apt**. Sur Debian 13, il active tout seul le dépôt `trixie-backports` (Hyprland 0.55, Quickshell 0.3) et ses priorités ; le reste vient des dépôts Debian. Ubuntu et les versions suivantes sont traitées de la même façon si les paquets Hyprland et Quickshell sont disponibles.

```sh
git clone https://github.com/BKNadir/prisme.git ~/dotfiles
~/dotfiles/install.sh
```

Hyprland 0.55 et Quickshell 0.3 sont pris en charge (les options plus récentes sont désactivées automatiquement). Les polices d'icônes Nerd sont téléchargées dans `/usr/share/fonts/truetype/prisme-nerd` (pour le bureau et l'écran de connexion) quand les paquets n'existent pas. Les noyaux et les firmwares restent sur la version stable, même quand `trixie-backports` est activé.

Testé en machine virtuelle sur **Debian 13.8 (trixie)** : installation complète, écran de connexion Prisme, session Hyprland/Quickshell, `qs-updates` (mise à jour apt), `prisme update` (nouveaux paquets via apt), zram, SSH, lanceur et réglages. Ubuntu n'a pas encore été essayé.

### Sur NixOS

Prisme s'installe comme module NixOS (nécessite **nixpkgs-unstable** : Hyprland 0.57+ avec la configuration en Lua, Quickshell 0.3).

Dans `configuration.nix` :

```nix
imports = [ /chemin/vers/dotfiles/nixos/prisme.nix ];
prisme.enable = true;
prisme.user = "toncompte";
# prisme.face = true;   # ajoute OpenCV pour le déverrouillage par le visage
```

Ou avec les flakes : `inputs.prisme.url = "github:BKNadir/prisme";` et `imports = [ inputs.prisme.nixosModules.default ];`.

Puis :

```sh
sudo nixos-rebuild switch
git clone https://github.com/BKNadir/prisme.git ~/dotfiles
~/dotfiles/install.sh --links
mkdir -p ~/Pictures/wallpaper && cp ~/dotfiles/wallpapers/*.jpg ~/Pictures/wallpaper/
```

Redémarre : l'écran de connexion Prisme s'affiche (testé sur NixOS unstable, nixpkgs du 28 décembre 2026). Les paquets viennent de NixOS ; pour mettre à jour, change `nixpkgs` ou `git pull` dans `~/dotfiles`. Sur NixOS, `prisme update` n'est pas utilisé ; il sert sur Arch et Debian/Ubuntu.

### Sur un Arch qui a déjà un bureau

Le script a été testé en machine virtuelle sur un Arch vierge et sur des installations de KDE, GNOME, Xfce et Hyprland. L'ancien bureau reste installé et se choisit à la connexion. À savoir :

- l'ancien écran de connexion (SDDM, GDM, LightDM…) n'est remplacé que si tu le demandes, et il reste installé ;
- PulseAudio et jack2 sont remplacés par PipeWire ;
- le verrouillage d'écran de GNOME ne marche qu'avec GDM : avec GNOME, mieux vaut garder ton écran de connexion ;
- la session Xfce Wayland demande d'installer `labwc`.

## Ce qu'il sait faire

### Le bureau

- Barre en îlots : bureaux, heure, musique en cours avec sa pochette, réseau, son, batterie, icônes des applications, à glisser pour les ranger ou les cacher. L’icône Wi-Fi affiche une marque 5G/6G sur les hautes bandes et une petite pastille 6 ou 7 pour le Wi-Fi 6/6E ou le Wi-Fi 7. Six styles de barre sont disponibles dans *Réglages → Barre*, flottants ou rattachés au bord haut ou bas : îlots, îlot pleine taille, îlot centré, îlots rattachés, îlot pleine taille rattaché et îlot centré rattaché.
- **Animations des fenêtres** : choisis comment les fenêtres s’ouvrent et se ferment (Pop, Zoom, Fondu, Glissement, Dépliage, Aucune), avec un aperçu en direct dans *Réglages → Apparence*.
- Lanceur : les applications les plus utilisées, toutes les autres, et une recherche qui trouve aussi les fenêtres ouvertes, les réglages et, au choix, les fichiers. Un clic droit désinstalle une application. Dans Réglages → Applications, choisissez son type (launchpad centré ou menu Démarrer qui se déroule depuis l'îlot gauche), les catégories à gauche ou en haut, une grille d'icônes ou une liste, l'affichage du champ de recherche et son animation d'ouverture et de fermeture (déroulement, zoom, fondu, glissement ou aucune).
- Historique du presse-papiers, captures d'écran, notifications, verrouillage.
- Notifications en huit apparences (verre, néon, terminal, BD, ticket, post-it, aurore, ligne) et huit mouvements, au choix dans Réglages → Notifications.
- Clair, sombre ou **OLED** (noir pur, écran par écran, avec une protection contre le marquage ; sur ces écrans, la couleur d'accentuation passe en blanc pur).
- Sélecteur de fonds d'écran animé, avec six fonds 4K à prismes en 3D avec des formes différentes (triangle, hexagone, dalle, coin, pentagone, cristal), chacun avec sa propre composition et son angle de rayon. Couleur d'accent au choix : les couleurs du fond d'écran ou une palette fixe ; blanche sur un écran en mode OLED. La galerie complète s'ouvre dans une fenêtre à part, toujours flottante (Super + T ne l'accolle pas).
- Six styles d'interface : verre, mat, néon, rétro, minimal et aurore, dans *Réglages → Apparence*.
- **Icônes à droite de la barre** : chacune peut être masquée, et glissée à une autre place. Dans *Réglages → Barre*.
- **Démarrage automatique** : les applications qui gèrent leur propre autostart (Steam, Discord…) y figurent aussi, et une fenêtre réduite dans la barre y est encore à la connexion suivante. Steam et Discord démarrent en arrière-plan, icône dans la barre.
- **Mémoire compressée** (zram), de 0 à la mémoire du PC : les applications ne sont plus fermées quand elle vient à manquer. Dans *Réglages → Stockage*.
- **Terminal** : bandeau d'accueil fastfetch et invite à bulles oh-my-posh aux couleurs du thème, avec un logo ASCII détaillé, carré et multicolore pour chaque distribution (Arch garde son propre art Prisme) ; proposé à l'installation, sauvegarde de l'ancien `~/.zshrc`.
- Interface traduite en **27 langues**.
- Polices du système au choix (interface, icônes, terminal), et aperçus dans les listes de thèmes d'icônes et de curseurs.
- **Météo** dans l'îlot central, avec une icône animée qui suit le temps qu'il fait dehors, et les cinq prochains jours dans son menu. Ville, unité, couleur ou monochrome, animée ou non : au choix.
- Le **bouton d'alimentation** ouvre un menu au lieu d'éteindre le PC d'un coup.
- **Déverrouillage avec le visage** sur les PC qui ont une caméra infrarouge, ou **avec le doigt**, à l'écran de verrouillage comme à l'écran de connexion ; le doigt peut aussi remplacer le mot de passe de `sudo`. Facultatif ; le mot de passe marche toujours.
- **Écran de verrouillage assorti à l'écran de connexion**, avec un bouton pour changer de compte (il ferme la session et revient à l'écran de connexion).
- Écran de connexion aux mêmes couleurs, au choix à l'installation, qui ouvre aussi les autres bureaux installés.

L'îlot central : calendrier, lecteur et météo. Quand la musique vient du téléphone, les boutons icônes de sortie audio (haut-parleur + téléphone / PC) s'affichent sous le lecteur, comme dans le panneau My Phone.

![Îlot central](docs/screenshots/island.webp)

Le lanceur (launchpad ou menu Démarrer) et l'historique du presse-papiers :

| ![Lanceur](docs/screenshots/launcher.webp) | ![Historique du presse-papiers](docs/screenshots/clipboard.webp) |
|:---:|:---:|
| *Lanceur (launchpad)* | *Historique du presse-papiers* |

Le type menu Démarrer, qui se déroule depuis l'îlot gauche, et ses réglages (Réglages → Applications) :

| ![Menu Démarrer](docs/screenshots/launcher-start.webp) | ![Réglages du lanceur](docs/screenshots/settings-launcher.webp) |
|:---:|:---:|
| *Menu Démarrer* | *Réglages du lanceur* |

Le sélecteur de fonds d'écran :

![Sélecteur de fonds d'écran](docs/screenshots/wallpaper.webp)

Le terminal (choix proposé à l'installation) : bandeau fastfetch et invite à bulles oh-my-posh aux couleurs du thème, avec son logo détaillé multicolore (ici Debian) :

![Terminal](docs/screenshots/terminal.webp)

L'écran de connexion :

![Écran de connexion](docs/screenshots/greeter.webp)

Il ouvre aussi les autres bureaux installés :

![Choix de la session](docs/screenshots/greeter-sessions.webp)

<details>
<summary><b>Le reste du bureau : notifications, aide, menu d'alimentation, verrouillage, démarrage</b></summary>

| ![Notifications](docs/screenshots/notification.webp) | ![La cloche de la barre](docs/screenshots/notification-bell.webp) |
|:---:|:---:|
| *Notifications* | *La cloche de la barre* |

Elles arrivent sur l'écran que vous utilisez, à l'endroit choisi : un coin ou le milieu d'un côté. Celles d'une même application sont empilées ; poussez-en une vers le bord pour la fermer. Celles que vous avez manquées attendent derrière la cloche de la barre jusqu'à la fin de la session.

![Tous les raccourcis](docs/screenshots/help.webp)

![Menu d'alimentation](docs/screenshots/power.webp)

![Écran verrouillé](docs/screenshots/lock.webp)

![Démarrage](docs/screenshots/boot.webp)

</details>

### Les réglages

Tout se règle dans une seule fenêtre : réseau et VPN, Bluetooth, imprimantes, écrans, son, énergie et limite de charge, clavier, souris, applications par défaut et au démarrage, comptes, stockage, accessibilité, raccourcis… Apparence regroupe les six styles de fenêtres, les palettes d’accentuation, les animations d’ouverture et de fermeture des fenêtres (Pop, Zoom, Fondu, Glissement, Dépliage, Aucune) avec un aperçu en direct, et les six styles de barre.

Les captures viennent d’une machine virtuelle de test avec des données d’exemple : comptes, réseaux Wi-Fi, appareils Bluetooth, imprimantes, périphériques audio, applications et informations système sont fictifs.

![Réglages](docs/screenshots/settings-appearance.webp)

<details>
<summary><b>Les pages de réglages</b></summary>

| ![Réseau et Internet](docs/screenshots/settings-network.webp) | ![Bluetooth](docs/screenshots/settings-bluetooth.webp) |
|:---:|:---:|
| *Réseau et Internet* | *Bluetooth* |
| ![My Phone](docs/screenshots/settings-phone.webp) | ![Accès à distance](docs/screenshots/settings-remote.webp) |
| *My Phone* | *Accès à distance* |
| ![Imprimantes](docs/screenshots/settings-printers.webp) | ![Apparence](docs/screenshots/settings-appearance.webp) |
| *Imprimantes* | *Apparence* |
| ![Fonds d'écran](docs/screenshots/settings-wallpaper.webp) | ![Notifications](docs/screenshots/settings-notifications.webp) |
| *Fonds d'écran* | *Notifications* |
| ![Barre](docs/screenshots/settings-bar.webp) | ![Son](docs/screenshots/settings-sound.webp) |
| *Barre* | *Son* |
| ![Écran](docs/screenshots/settings-screens.webp) | ![Énergie et batterie](docs/screenshots/settings-power.webp) |
| *Écran* | *Énergie et batterie* |
| ![Clavier](docs/screenshots/settings-keyboard.webp) | ![Souris et pavé tactile](docs/screenshots/settings-mouse.webp) |
| *Clavier* | *Souris et pavé tactile* |
| ![Tablette et tactile](docs/screenshots/settings-tablet.webp) | ![Applications](docs/screenshots/settings-applications.webp) |
| *Tablette et tactile* | *Applications* |
| ![Langue, heure et région](docs/screenshots/settings-language.webp) | ![Comptes et sécurité](docs/screenshots/settings-accounts.webp) |
| *Langue, heure et région* | *Comptes et sécurité* |
| ![Stockage](docs/screenshots/settings-storage.webp) | ![Système et mises à jour](docs/screenshots/settings-system.webp) |
| *Stockage* | *Système et mises à jour* |
| ![Accessibilité](docs/screenshots/settings-accessibility.webp) | ![Raccourcis](docs/screenshots/settings-shortcuts.webp) |
| *Accessibilité* | *Raccourcis* |
| ![Custom (Lua)](docs/screenshots/settings-custom.webp) | |
| *Custom (Lua)* | |

</details>

Les réglages courants sont aussi dans les menus de la barre :

| ![Wi-Fi](docs/screenshots/wifi.webp) | ![Son](docs/screenshots/sound-menu.webp) |
|:---:|:---:|
| *Wi-Fi* | *Son* |
| ![Système](docs/screenshots/system.webp) | ![Réglages rapides](docs/screenshots/quick-settings.webp) |
| *Système* | *Réglages rapides* |

### L'accès à distance

**Réglages > Accès à distance** ouvre le PC à tes autres machines, et tout est éteint tant que tu ne l'allumes pas :

- **SSH** : un terminal de ce PC. Les clés qui l'ouvrent y sont listées, à ajouter ou à retirer, tout comme celles que ce PC utilise.
- **Bureau à distance (RDP)** : l'écran, avec le clavier, la souris, le son et le presse-papiers, depuis le client fourni avec Windows ou n'importe quel autre. Il a son propre mot de passe, un message prévient quand quelqu'un est connecté, et l'écran se verrouille à son départ. Il utilise [hypr-rdp](https://github.com/MuNeNICK/hypr-rdp), un projet jeune, compilé sur le PC quand tu le demandes, ce qui prend plusieurs minutes. Garde-le sur ton propre réseau, et passe par un VPN de l'extérieur.

Dans l'autre sens, Remmina (RDP, VNC et SSH) est proposé à l'installation. Une fois connecté, les raccourcis du bureau vont à l'autre PC ; la touche Ctrl de droite les rend.

### Le son

Les **canaux virtuels** sont désactivés par défaut ; active-les dans Réglages → Son. Ils sont rangés en deux catégories, façon Wave Link :

- **Lecture** : chaque canal (Système, Jeux, Discussion, Navigateur, Média…) est un périphérique de sortie audio pour tes applications. Règle ce que tu entends et, pour chaque canal d'enregistrement, le niveau envoyé dans son mix. Un canal d'enregistrement peut aussi être choisi parmi les sorties d'un canal de lecture : son son y arrive alors comme sur un périphérique.
- **Enregistrement** : chaque canal est un micro virtuel (« Stream » par défaut) et son propre périphérique de lecture. Dans OBS ou Discord, choisis « Stream » comme micro ; tu peux ajouter d'autres canaux d'enregistrement et leur donner des entrées micro.

Le bouton **Applications** de chaque canal de lecture indique combien d'applications l'utilisent. Un clic ouvre la fenêtre Applications : les applications du canal (avec celles qui jouent en ce moment), un bouton pour retirer chacune, et une recherche pour en ajouter d'autres à la liste.

Une **réduction de bruit** du micro (menu Son, sous le micro) enlève le bruit autour de toi et ce que joue le PC, pour toutes les applications qui utilisent le micro habituel. Elle est éteinte au départ.

![Canaux de son](docs/screenshots/sound-channels.webp)

![Applications d’un canal de son](docs/screenshots/sound-channels-apps.webp)

### Les outils intégrés

Leurs fenêtres ont des boutons pour réduire dans la barre (`Super + X`) et passer en plein écran (`Super + F`), à côté de la croix.

- **Fichiers** : onglets, deux panneaux, glisser-déposer, partages réseau (SMB, NFS, SFTP, FTP, WebDAV) et mémoire du téléphone.
  - **Affichage** : un bouton unique pour choisir entre liste détaillée (colonnes au choix parmi taille, extension, type, type MIME, permissions, mode, propriétaire, groupe, ID utilisateur/groupe, liens, dates de modification, création, accès et métadonnées, cible du lien et inode), petites icônes et grandes icônes ; les images et les vidéos s'affichent en aperçu quand c'est possible.
  - **Corbeille** : supprimer définitivement un élément ou vider toute la corbeille depuis le gestionnaire de fichiers.
  - **Aperçu** : un clic sur un fichier montre ce qu'il contient à côté de la liste : images, vidéos, musique, PDF, texte et code, Word, Excel, PowerPoint, OpenDocument, livres numériques, polices, archives. Tire son bord pour changer sa largeur ; `F3` le cache ou l'affiche. Les aperçus et miniatures sont mis en cache en mémoire et dans `~/.cache/prisme/peek` (256 Mo max), pour s'afficher immédiatement ensuite.
  - **Archives** : ouvre zip, 7z, rar, tar.* et d'autres, crée des zip, 7z et tar.gz, avec un mot de passe si tu veux.
  - **Copies, déplacements et suppressions** : une barre de progression s'affiche en haut de la fenêtre, avec un bouton pour annuler après confirmation.
  - **Enregistrer sous / Ouvrir** : les applications qui passent par le portail du bureau utilisent le sélecteur dérivé de Fichiers, à la place de celui de GTK.
- **Calculatrice** avec fonctions, variables et courbes.
- **Gestionnaire des tâches**.
- **Mises à jour** depuis la barre : Prisme lui-même, pacman, AUR, Flatpak et Snap, avec la raison si un paquet échoue.

![Fichiers](docs/screenshots/files.webp)

![Calculatrice](docs/screenshots/calculator.webp)

![Courbe](docs/screenshots/graph.webp)

![Gestionnaire des tâches](docs/screenshots/tasks.webp)

### Visage et empreinte

La page n'apparaît que sur un PC qui a une caméra infrarouge ou un lecteur d'empreinte reconnu. Rien n'est actif tant que tu n'as pas ajouté un visage ou un doigt, et le mot de passe marche toujours.

- **Visage** : pour l'écran de verrouillage et l'écran de connexion. La fenêtre te guide, avec l'image de la caméra, et demande d'abord ton mot de passe. Aucune image n'est gardée, seulement des nombres qui restent sur le PC. Après cinq visages inconnus, il ne reste que le mot de passe.
- **Doigt** : pour l'écran de verrouillage et l'écran de connexion, et pour `sudo` dans le terminal si tu l'actives. À la connexion, le trousseau se déverrouille automatiquement avec la clé enregistrée (Réglages → Comptes). Après dix secondes ou deux doigts refusés, `sudo` demande le mot de passe.

![Visage et empreinte](docs/screenshots/settings-identity.webp)

> Le visage est pratique, pas plus sûr qu'un mot de passe : une photo bien imprimée ou une personne qui te ressemble peut être acceptée.

### Tablette et convertible

- Passage automatique en mode tablette quand l'écran est replié, avec une interface plus grande.
- **Clavier tactile** complet, avec Ctrl, Alt, Super, AltGr et les flèches.
- Rotation automatique de l'écran, du tactile et du stylet, avec un assistant qui apprend comment ton PC se replie et tourne.
- Clavier et touchpad du PC coupés quand l'écran est replié.
- **Capot fermé avec un autre écran** : l'écran du portable et la rotation s'éteignent, et tu as cinq secondes pour cliquer ou appuyer sur une touche et continuer. Sinon, le PC se verrouille et se met en veille. S'il est gardé éveillé, il se verrouille seulement. Réglages → Énergie change ce délai, ou désactive la question : le PC reste alors allumé.
- **Vidéo en cours** : le PC ne se verrouille pas, n'éteint pas l'écran et ne se met pas en veille tant qu'une fenêtre en plein écran ou un lecteur vidéo visible joue du son, même si le lecteur ne le demande pas.

![Clavier tactile](docs/screenshots/keyboard.webp)

![En portrait](docs/screenshots/portrait.webp)

L'assistant demande de replier et de tourner le PC, et apprend ainsi ses capteurs :

<details>
<summary><b>Le calibrage, étape par étape</b></summary>

| ![1. Départ](docs/screenshots/calibration-1.webp) | ![2. Replier l'écran](docs/screenshots/calibration-2.webp) | ![3. Tenir en paysage](docs/screenshots/calibration-3.webp) |
|:---:|:---:|:---:|
| *1. Départ* | *2. Replier l'écran* | *3. Tenir en paysage* |
| ![4. Tourner](docs/screenshots/calibration-4.webp) | ![5. Vérifier le sens](docs/screenshots/calibration-5.webp) | ![6. Retourner](docs/screenshots/calibration-6.webp) |
| *4. Tourner* | *5. Vérifier le sens* | *6. Retourner* |
| ![7. Essayer](docs/screenshots/calibration-7.webp) | ![8. Déplier](docs/screenshots/calibration-8.webp) | ![9. Terminé](docs/screenshots/calibration-9.webp) |
| *7. Essayer* | *8. Déplier* | *9. Terminé* |

</details>

### My Phone

Relie un téléphone Android au bureau, à la manière de Link to Windows : notifications, messages, appels, contacts, photos, applications et écran du téléphone, envoi de fichiers, presse-papiers, musique et partage de connexion allumé depuis le PC. La sortie audio du téléphone se choisit à tout moment dans le panneau My Phone ou l'îlot central, même sans musique en cours : boutons icônes **haut-parleur + téléphone** (sur le téléphone ou son casque) et **haut-parleur + PC** (sur le PC) ; l'option active est en couleur, l'inactive est grise avec un haut-parleur barré. Quand sa musique est écoutée sur le PC, les deux partagent le même volume : régler l'un règle l'autre.

| ![Accueil](docs/screenshots/my-phone.webp) | ![Messages](docs/screenshots/my-phone-messages.webp) | ![Notifications](docs/screenshots/my-phone-notifications.webp) |
|:---:|:---:|:---:|
| *Accueil* | *Messages* | *Notifications* |
| ![Appels](docs/screenshots/my-phone-calls.webp) | ![Photos](docs/screenshots/my-phone-photos.webp) | ![Applications](docs/screenshots/my-phone-apps.webp) |
| *Appels* | *Photos* | *Applications* |

Sur les captures, le téléphone est un téléphone de démonstration : les noms et numéros sont fictifs. L'accueil montre les lecteurs et le sélecteur de sortie audio (haut-parleur + téléphone / haut-parleur + PC).

Il faut l'application « Lien avec Windows » sur le téléphone et un compte Microsoft. Cette partie est écrite en Rust, dans `my-phone/`. Elle a été essayée avec peu de téléphones. Ce projet n'est pas lié à Microsoft.

### La zone Custom

Chaque PC a ses particularités. Un fichier Lua déposé dans `~/.config/hypr/custom/` ajoute une fonction, qui s'active ou se désactive dans *Réglages → Custom*. Ces fichiers restent sur ton PC et ne sont jamais envoyés dans le dépôt.

Par exemple : activer le pavé numérique lumineux d'un touchpad.

## Raccourcis utiles

| Touches | Action |
|---|---|
| `Super + H` | Aide : tous les raccourcis |
| `Super + Entrée` | Terminal |
| `Super + D` | Lanceur |
| `Super + E` | Fichiers |
| `Super + M` | Lecteur de musique : ouvre celui par défaut, ou affiche / masque ceux en arrière-plan |
| `Super + C` | Calculatrice |
| `Super + V` | Historique du presse-papiers |
| `Super + I` | Réglages |
| `Super + W` | Fond d'écran |
| `Super + Q` | Fermer la fenêtre |
| `Super + Shift + S` | Capturer une zone |
| `Super + L` | Verrouiller |
| `Super + Ctrl + K` | Changer de disposition de clavier |
| `Super + Ctrl + Q` | Menu d'alimentation |
| `Ctrl + Shift + Échap` | Gestionnaire des tâches |

Ils se changent dans *Réglages → Raccourcis*.

On peut configurer plusieurs claviers dans *Réglages → Clavier*, depuis la liste ou en pressant quelques touches pour les reconnaître. Les raccourcis gardent leur place sur tous (la rangée des chiffres reste celle des espaces, en AZERTY comme en QWERTY), seules les lettres suivent la disposition, et l'aide affiche les bonnes touches.

## Limites connues

- Arch Linux, les distributions basées dessus (pacman), Debian/Ubuntu (apt) et NixOS (nixpkgs-unstable) pour le moment.
- Testé sur peu de matériel : les cartes NVIDIA et les autres PC convertibles n'ont pas encore été essayés.
- Le déverrouillage avec le visage n'a été essayé que sur un seul PC, et l'empreinte seulement avec un lecteur simulé.
- Debian/Ubuntu : Hyprland 0.55 et Quickshell 0.3 viennent des dépôts (backports sur Debian) ; le bureau à distance `hypr-rdp` n'existe que sur Arch (AUR).

## Contribuer

Toute aide est la bienvenue, avec ou sans IA : signaler un problème, le corriger, traduire, proposer une idée. Ouvre une [issue](https://github.com/BKNadir/prisme/issues) ou une pull request.

Dis simplement quel PC tu as et comment tu as testé ton changement.

## Remerciements

- [Hyprland](https://hypr.land) et [Quickshell](https://quickshell.org), sans qui rien de tout ça n'existerait.
- [qs-wallpaper-picker](https://github.com/magetsu002/qs-wallpaper-picker) de magetsu002, dont l'allure a inspiré le sélecteur de fonds d'écran.
- [Open-Meteo](https://open-meteo.com), qui fournit les données météo.
- [OpenCV](https://opencv.org) et ses [modèles](https://github.com/opencv/opencv_zoo), qui reconnaissent le visage, et [fprintd](https://fprint.freedesktop.org), qui lit les empreintes.
