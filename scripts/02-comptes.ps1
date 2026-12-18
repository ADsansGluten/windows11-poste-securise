<#
.SYNOPSIS
  Étape 2 : comptes locaux et groupe métier.
.DESCRIPTION
  Crée les comptes standards mberrada, cfontaine et lhaddad, le groupe
  commerciaux, et vérifie que le compte Administrateur intégré est désactivé.
  Les mots de passe sont saisis au clavier : aucun n'est écrit dans ce script.
#>

$comptes = @(
    @{ Nom = 'mberrada';  NomComplet = 'Malik Berrada';  Description = "Chargé d'affaires, service commercial" }
    @{ Nom = 'cfontaine'; NomComplet = 'Claire Fontaine'; Description = 'Commerciale' }
    @{ Nom = 'lhaddad';   NomComplet = 'Lina Haddad';    Description = 'Stagiaire jusqu''au 31/03/2027'
       Expiration = [datetime]'2027-03-31 23:59' }
)

foreach ($c in $comptes) {
    $mdp = Read-Host "Mot de passe pour $($c.Nom)" -AsSecureString
    $params = @{
        Name        = $c.Nom
        FullName    = $c.NomComplet
        Description = $c.Description
        Password    = $mdp
    }
    # Le compte de la stagiaire se désactive seul à la fin du stage
    if ($c.Expiration) { $params.AccountExpires = $c.Expiration }
    New-LocalUser @params
    Add-LocalGroupMember -Group 'Utilisateurs' -Member $c.Nom
}

# Groupe métier : on donne les droits au groupe, pas aux personnes
New-LocalGroup -Name 'commerciaux' -Description 'Service commercial'
Add-LocalGroupMember -Group 'commerciaux' -Member 'mberrada', 'cfontaine'

# Vérifications
Get-LocalGroupMember -Group 'commerciaux'
Get-LocalGroupMember -Group 'Administrateurs'
Get-LocalUser | Format-Table Name, Enabled, AccountExpires
net user lhaddad
