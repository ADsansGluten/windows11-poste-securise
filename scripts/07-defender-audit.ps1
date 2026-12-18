<#
.SYNOPSIS
  Étape 6 : Microsoft Defender et audit des échecs d'ouverture de session.
#>

Update-MpSignature
Get-MpComputerStatus | Format-List AntivirusEnabled, RealTimeProtectionEnabled, AntivirusSignatureVersion, AntivirusSignatureLastUpdated

# Audit des échecs (nom de sous-catégorie en français sur un Windows FR)
auditpol /set /subcategory:"Ouvrir la session" /failure:enable
auditpol /get /subcategory:"Ouvrir la session"

# Après un échec de connexion volontaire, on retrouve l'événement 4625
Get-WinEvent -FilterHashtable @{ LogName = 'Security'; Id = 4625 } -MaxEvents 1 | Format-List TimeCreated, Id, Message
