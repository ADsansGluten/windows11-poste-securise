<#
.SYNOPSIS
  Étape 4 : pare-feu et Bureau à distance.
.DESCRIPTION
  Pare-feu actif sur les trois profils avec l'entrant bloqué par défaut,
  règle explicite contre Telnet, RDP avec NLA réservé à adm-it.
  La stratégie de mots de passe (12 caractères, complexité, verrouillage
  après 5 échecs) a été réglée dans secpol.msc > Stratégies de comptes.
#>

# Pare-feu : tout ce qui n'est pas autorisé par une règle est refusé
Set-NetFirewallProfile -Profile Domain, Private, Public -Enabled True -DefaultInboundAction Block
Get-NetFirewallProfile | Format-Table Name, Enabled, DefaultInboundAction

# Telnet envoie tout en clair, mots de passe compris : on le bloque explicitement
New-NetFirewallRule -DisplayName 'Bloquer Telnet 23' -Direction Inbound -Protocol TCP -LocalPort 23 -Action Block

# Bureau à distance activé...
Set-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -Name fDenyTSConnections -Value 0
Enable-NetFirewallRule -DisplayGroup 'Bureau à distance'

# ...avec authentification au niveau du réseau (NLA)
Set-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp' -Name UserAuthentication -Value 1

# Seul adm-it est dans le groupe Utilisateurs du Bureau à distance :
# les comptes métier ne peuvent pas se connecter à distance
Add-LocalGroupMember -Group 'Utilisateurs du Bureau à distance' -Member 'adm-it'
Get-LocalGroupMember -Group 'Utilisateurs du Bureau à distance'
