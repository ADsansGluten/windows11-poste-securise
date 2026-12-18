<#
.SYNOPSIS
  Étape 1 : configuration de base du poste CTS-COM-03.
.DESCRIPTION
  Nom de l'ordinateur, fuseau horaire de Paris, synchronisation de l'horloge
  et contrôle réseau couche par couche.
  À lancer dans un PowerShell administrateur (session adm-it).
#>

# Nom du poste selon la charte de nommage CTS-DSI-001 (redémarrage nécessaire)
if ($env:COMPUTERNAME -ne 'CTS-COM-03') {
    Rename-Computer -NewName 'CTS-COM-03'
    Write-Warning 'Poste renommé : redémarrer avant de continuer.'
}

# Fuseau horaire de Paris
Set-TimeZone -Id 'Romance Standard Time'
Get-TimeZone

# Service de temps : démarrage automatique puis synchronisation forcée
Set-Service -Name w32time -StartupType Automatic
Start-Service -Name w32time
w32tm /resync
w32tm /query /status

# Réseau, couche par couche : adresse et passerelle, Internet par IP, puis DNS
ipconfig
ping 8.8.8.8 -n 2
nslookup www.google.com
ping www.google.com -n 2
