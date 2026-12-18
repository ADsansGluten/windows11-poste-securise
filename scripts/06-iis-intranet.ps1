<#
.SYNOPSIS
  Étape 5 : intranet de démonstration sous IIS.
#>

Enable-WindowsOptionalFeature -Online -FeatureName IIS-WebServerRole -All

# Remplace la page par défaut
@'
<!DOCTYPE html>
<html lang="fr">
<head><meta charset="utf-8"><title>Intranet Contoso - CTS-COM-03</title></head>
<body><h1>Intranet Contoso - CTS-COM-03</h1></body>
</html>
'@ | Set-Content -Path 'C:\inetpub\wwwroot\index.html' -Encoding UTF8

# Le site doit revenir seul après un redémarrage
Set-Service -Name W3SVC -StartupType Automatic
Get-Service -Name W3SVC | Format-Table Name, Status, StartType

# Règle HTTP ajoutée par IIS
Get-NetFirewallRule -DisplayName 'World Wide Web (HTTP-entrant)' | Format-Table DisplayName, Enabled, Action

# Depuis la machine hôte :
#   Test-NetConnection 192.168.92.130 -Port 80
#   puis http://192.168.92.130 dans le navigateur
