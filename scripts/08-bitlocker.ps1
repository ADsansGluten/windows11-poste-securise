<#
.SYNOPSIS
  Étape 7 : chiffrement BitLocker du disque C:.
.DESCRIPTION
  Protecteur TPM + mot de passe de récupération de 48 chiffres.
  Penser à éjecter l'ISO d'installation du lecteur DVD virtuel avant :
  tant qu'il était monté, BitLocker refusait de démarrer.
  La clé de récupération s'affiche à l'écran : la sauvegarder HORS de la VM
  (fichier sur la machine hôte, clé USB, coffre de la DSI) et ne jamais la
  publier ni la laisser uniquement sur le disque chiffré.
#>

manage-bde -on C: -UsedSpaceOnly -SkipHardwareTest -RecoveryPassword

# Suivi du chiffrement (sans afficher la clé)
Get-BitLockerVolume -MountPoint C: | Format-List MountPoint, VolumeStatus, ProtectionStatus, EncryptionPercentage, KeyProtector
