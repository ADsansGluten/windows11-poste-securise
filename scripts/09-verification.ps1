<#
.SYNOPSIS
  Contrôle global après redémarrage (point 19 de la checklist).
.DESCRIPTION
  Vérifie en un seul bloc que tout est resté en place : pare-feu, services,
  BitLocker, ACL et groupes. Ensuite : snapshot VMware s2-poste-conforme.
#>

Get-NetFirewallProfile | Format-Table Name, Enabled, DefaultInboundAction
Get-Service -Name W3SVC, TermService, WinDefend | Format-Table Name, Status, StartType
Get-BitLockerVolume -MountPoint C: | Format-Table MountPoint, VolumeStatus, ProtectionStatus
icacls C:\Commercial
Get-LocalGroupMember -Group 'Administrateurs'
Get-LocalGroupMember -Group 'commerciaux'
Get-LocalGroupMember -Group 'Utilisateurs du Bureau à distance'
