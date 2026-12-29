Vérifications locales
winget --version
winget source list
powershell.exe -NoProfile -STA -File .\Recherche-WinGet-1.1.0.ps1 -SelfTest

Essai avec vraie recherche, installation simulée
powershell.exe -NoProfile -STA -File .\Recherche-WinGet-1.1.0.ps1 -WhatIf

Utilisation normale
powershell.exe -NoProfile -STA -File .\Recherche-WinGet-1.1.0.ps1

Pour PowerShell 7, remplace powershell.exe par pwsh.exe. En mode MTA, le script relance la même édition en STA et conserve la simulation. Garde la console ouverte pour les demandes WinGet.

La saisie part vers la source winget après 480 ms. Ne saisis pas de secrets. Essaie Firefox puis firefx. Les propositions locales utilisent un lexique limité et des fragments du texte uniquement si WinGet signale zéro résultat. La liste affiche jusqu'à 60 lignes. Les entêtes français ou anglais sont attendus. Un format différent, des caractères larges ou des ID tronqués peuvent masquer des résultats.
Si la source ne répond pas, essaie winget search --source winget --query Firefox dans la console et lis les conditions éventuelles.
Avant de confirmer, vérifie l’ID et l’éditeur avec winget show --id Mozilla.Firefox --exact --source winget en adaptant l’ID. WinGet choisit la dernière version disponible et peut demander une élévation ou installer des dépendances. Aucune acceptation automatique.

Tests simulés PowerShell 7.6.3 sous Linux et analyse statique PSScriptAnalyzer pour 5.1. Exécution sous Windows, WPF et WinGet réel non vérifiés. Conserve le fichier en UTF-8 avec BOM.
