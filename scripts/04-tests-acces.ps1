<#
.SYNOPSIS
  Tests d'accès croisés (moindre privilège).
.DESCRIPTION
  À lancer dans la session de chaque utilisateur, pas en administrateur.
#>

switch ($env:USERNAME) {
    'cfontaine' {
        # cfontaine crée un fichier dans le dossier partagé
        Set-Content -Path 'C:\Commercial\test.txt' -Value 'Créé par cfontaine'
    }
    'mberrada' {
        # mberrada peut lire et modifier le fichier de sa collègue
        Get-Content -Path 'C:\Commercial\test.txt'
        Add-Content -Path 'C:\Commercial\test.txt' -Value 'Modifié par mberrada'
    }
    'lhaddad' {
        # La stagiaire doit recevoir « accès refusé » sur les deux chemins
        whoami
        Get-ChildItem C:\Commercial
        Get-ChildItem C:\Users\mberrada
    }
    default { Write-Warning "Aucun test prévu pour $env:USERNAME" }
}
