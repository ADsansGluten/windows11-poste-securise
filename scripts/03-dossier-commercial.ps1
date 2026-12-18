<#
.SYNOPSIS
  Étape 3 : dossier partagé C:\Commercial et ACL NTFS.
.DESCRIPTION
  Coupe l'héritage, puis donne le contrôle total à SYSTEM et aux
  Administrateurs et le droit Modification au groupe commerciaux.
  Lecture du résultat :
    F = contrôle total, M = modification (lire, écrire, supprimer,
    mais pas changer les droits), (OI) = s'applique aux fichiers,
    (CI) = s'applique aux sous-dossiers.
#>

New-Item -Path 'C:\Commercial' -ItemType Directory -Force | Out-Null

# Coupe l'héritage sans recopier les droits hérités de C:\ (le groupe Utilisateurs disparaît)
icacls C:\Commercial /inheritance:r

# /grant:r remplace les droits existants de chaque compte
icacls C:\Commercial /grant:r 'SYSTEM:(OI)(CI)F' 'Administrateurs:(OI)(CI)F' 'commerciaux:(OI)(CI)M'

icacls C:\Commercial
