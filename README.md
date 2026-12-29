# Recherche WinGet

`v1.1.0`　`Windows 10 / 11`　`PowerShell 5.1 / 7.x`　[`Licence MIT`](LICENSE)

**Recherche et installe des applications Windows depuis une interface PowerShell.** Compare les résultats de WinGet, vérifie l’identifiant du paquet et prévisualise la commande avant de lancer l’installation.

**[Télécharger le script 1.1.0](https://raw.githubusercontent.com/Esteban-Esbert/Recherche-WinGet/main/Recherche-WinGet-1.1.0.ps1)** · [Démarrage rapide](#démarrage-rapide) · [Dépannage](#dépannage) · [Contribuer](#contribuer)

## Démarrage rapide

### 1. Vérifier les prérequis

| Composant | Configuration attendue |
| --- | --- |
| Système | Windows 10 ou 11 avec une session graphique et WPF |
| PowerShell | Windows PowerShell 5.1 ou PowerShell 7.x sous Windows. La version 5.1 suffit. |
| WinGet | Version récente d’App Installer avec l’alias `winget.exe` actif et la source `winget` accessible |

Enregistre le [fichier PowerShell](./Recherche-WinGet-1.1.0.ps1) dans un dossier local. Si ton navigateur affiche le code, utilise **Ctrl + S** et conserve l’extension `.ps1`. Vérifie le contenu du fichier et respecte la politique d’exécution de ton organisation.

Ouvre Windows PowerShell dans ce dossier et vérifie que WinGet reconnaît la source `winget`.

```powershell
winget --version
winget source list
```

### 2. Essayer sans installer

```powershell
powershell.exe -NoProfile -STA -File .\Recherche-WinGet-1.1.0.ps1 -WhatIf
```

Dans la fenêtre **SIMULATION**, saisis `Firefox`. Sélectionne une ligne puis clique sur **Simuler la sélection** pour lire la commande qui serait exécutée.

Essaie ensuite `firefx`. Si WinGet ne trouve aucun paquet, clique sur la suggestion `firefox` pour relancer la recherche.

> [!IMPORTANT]
> Avec `-WhatIf`, les recherches sont réelles. Seule l’installation est simulée. Après 480 ms sans frappe, le script transmet la saisie à WinGet dès qu’elle contient au moins deux caractères. Ne saisis aucun secret.

### 3. Installer une application

Ferme la simulation et relance le script en mode normal.

```powershell
powershell.exe -NoProfile -STA -File .\Recherche-WinGet-1.1.0.ps1
```

1. Compare le **nom**, l’**ID**, la **version** et la **source** des résultats.
2. Vérifie l’éditeur dans la console avec `winget show --id Mozilla.Firefox --exact --source winget`, en remplaçant `Mozilla.Firefox` par l’ID sélectionné.
3. Clique sur **Installer la sélection** et confirme après avoir relu l’ID. Garde la console ouverte pour répondre aux demandes de WinGet.

Le script traite une application à la fois avec `--id`, `--exact`, `--source winget` et `--no-upgrade`. WinGet choisit la dernière version disponible au moment de l’installation. Il peut installer des dépendances ou demander une élévation de privilèges. Le script n’accepte aucun contrat automatiquement.

> [!TIP]
> Avec PowerShell 7, remplace `powershell.exe` par `pwsh.exe` dans les commandes. WPF utilise le mode `STA`. Depuis une session `MTA`, le script se relance dans la même édition en `STA` et conserve le mode simulation.

## Recherche et suggestions

| Situation | Comportement |
| --- | --- |
| Recherche en cours | La fenêtre reste disponible. Modifier la saisie remplace la recherche précédente. |
| Paquets trouvés | Le tableau affiche jusqu’à 60 résultats de la source `winget`. |
| Aucun paquet trouvé | Des boutons proposent, si possible, des noms proches, des synonymes ou des fragments de la saisie. |
| Erreur WinGet ou réseau | Le message d’erreur s’affiche sans déclencher de suggestions. La recherche expire après 40 secondes. |

Les suggestions utilisent un **lexique local limité**. Par exemple, `navigateur` peut proposer Firefox, Chrome et Brave. Une suggestion lance une nouvelle recherche sans installer de paquet.

## Tests

Pour contrôler la logique du script avec des données simulées, sans ouvrir la fenêtre ni appeler WinGet, exécute la commande suivante.

```powershell
powershell.exe -NoProfile -STA -File .\Recherche-WinGet-1.1.0.ps1 -SelfTest
```

Le test vérifie notamment la lecture du tableau, les suggestions, la distinction entre une erreur et une recherche vide, le rejet des ID tronqués et l’échappement des arguments. Un message `OK` indique sa réussite.

Esteban a confirmé le fonctionnement sur son PC sous **Windows PowerShell 5.1**. Les contrôles complémentaires ont inclus des tests simulés sous PowerShell 7.6.3 sur Linux et une analyse statique avec PSScriptAnalyzer pour 5.1. Ces vérifications ne couvrent pas toutes les versions de Windows, de PowerShell et de WinGet, ni tous les scénarios d’installation.

## Dépannage

| Symptôme | Vérification |
| --- | --- |
| Alias WinGet introuvable | Vérifie App Installer et l’alias d’exécution `winget.exe` dans les paramètres Windows. Le script le cherche dans `%LOCALAPPDATA%\Microsoft\WindowsApps`. |
| Source inaccessible ou délai dépassé | Exécute `winget search --source winget --query Firefox` dans la console. Vérifie la connexion et lis les conditions éventuelles. |
| Résultats incomplets ou en-tête non reconnu | Précise le nom ou l’ID et compare avec la sortie de la commande précédente. Le script lit le tableau texte français ou anglais. Un changement de format, des caractères larges ou des ID tronqués peuvent masquer des lignes. |
| Fenêtre absente | Vérifie que WPF est disponible et lance la commande avec `-STA` depuis une session graphique Windows. |
| Installation interrompue | Consulte la console pour les demandes en attente et le code d’erreur, puis ouvre les journaux avec `winget --logs`. |

## Contribuer

Pour [signaler un problème](https://github.com/Esteban-Esbert/Recherche-WinGet/issues), indique les versions de Windows, PowerShell (`$PSVersionTable.PSVersion`) et WinGet, les étapes de reproduction et le message obtenu. Retire les données personnelles et les secrets.

Pour proposer une modification, conserve l’encodage **UTF-8 avec BOM** du script pour Windows PowerShell 5.1. Lance `-SelfTest`, vérifie l’interface avec `-WhatIf` et précise les environnements testés dans ta demande de fusion.

## Auteur et licence

Développé par [Esteban-Esbert](https://github.com/Esteban-Esbert).  
Copyright © 2026 Esteban-Esbert · [Licence MIT](LICENSE)

