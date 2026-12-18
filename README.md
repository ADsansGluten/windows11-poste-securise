# Déployer et sécuriser un poste Windows 11 (CTS-COM-03)

![Couverture du projet](docs/captures/00-couverture.jpg)

Projet d'évaluation finale du module **Virtualisation et Administration Poste Client** (Bachelor 1 Informatique, Ynov Sophia, 2026), encadré par Brice Bazine.

Scénario : en tant que technicien IT de l'entreprise fictive Contoso Technologies Services, je prépare de zéro le poste CTS-COM-03 de Malik Berrada, nouveau chargé d'affaires du service commercial. Le poste doit respecter la politique de sécurité de l'entreprise, puis être validé par une checklist de conformité de 19 points, chacun avec sa commande de vérification et sa preuve.

**Résultat : 19 points sur 19 conformes, vérifiés après redémarrage complet.** 📄 [Checklist rendue (PDF)](docs/LAVIGNE_Adrien_Checklist_CTS-COM-03.pdf)

`VMware Workstation` `Windows 11` `PowerShell` `NTFS` `UAC` `Pare-feu Defender` `RDP / NLA` `IIS` `auditpol` `BitLocker`

---

## Sommaire

1. [Architecture de la VM](#1-architecture-de-la-vm)
2. [Installation et configuration du système](#2-installation-et-configuration-du-système)
3. [Comptes et permissions](#3-comptes-et-permissions)
4. [Durcissement](#4-durcissement)
5. [Service intranet IIS](#5-service-intranet-iis)
6. [Validation](#6-validation)
7. [Problèmes rencontrés](#7-problèmes-rencontrés)
8. [Checklist de conformité](#8-checklist-de-conformité)
9. [Contenu du dépôt](#9-contenu-du-dépôt)

---

## 1. Architecture de la VM

| Élément | Valeur |
|---|---|
| Hyperviseur | VMware Workstation |
| Système | Windows 11 Éducation x64, comptes locaux uniquement |
| Ressources | 2 vCPU, 4 Go de RAM, disque de 64 Go |
| Sécurité matérielle | TPM 2.0 virtuel |
| Réseau | NAT VMware, adresse 192.168.92.130/24, passerelle et DNS 192.168.92.2 |
| Snapshots | `s1-installation-propre` (après installation), `s2-poste-conforme` (état livrable) |

```
 Machine hôte ── NAT VMware (192.168.92.0/24) ── VM CTS-COM-03 (192.168.92.130)
      │                                               │
      └── Internet ◄── sortie via l'hôte              ├── 80/tcp   HTTP intranet   autorisé
                                                      ├── 3389/tcp RDP (adm-it)    autorisé
                                                      ├── 23/tcp   Telnet          bloqué explicitement
                                                      └── tout le reste en entrée  bloqué par défaut
```

**Pourquoi NAT ?** La VM sort sur Internet en passant par la machine hôte (mises à jour, signatures Defender) sans être visible sur le réseau de l'entreprise. En Bridged, elle serait directement exposée sur le LAN ; en Host-only, elle n'aurait pas Internet.

**Pourquoi un TPM ?** Windows 11 l'exige pour s'installer, et il sert à protéger les clés de chiffrement, notamment celles de BitLocker.

### Comptes du poste

| Compte | Rôle | Type | Particularité |
|---|---|---|---|
| `adm-it` | Technicien (administration du poste) | Administrateur | Seul compte autorisé en RDP |
| `mberrada` | Malik Berrada, chargé d'affaires | Standard | Membre de `commerciaux` |
| `cfontaine` | Claire Fontaine, commerciale | Standard | Membre de `commerciaux` |
| `lhaddad` | Lina Haddad, stagiaire | Standard | Expire le 31/03/2027, hors groupe métier |
| `Administrateur` | Compte intégré | | Désactivé |

---

## 2. Installation et configuration du système

- Installation de Windows 11 Éducation avec un **compte local nominatif** `adm-it` : aucun compte Microsoft, le poste ne dépend pas d'Internet pour se connecter, et on sait qui fait quoi. Le compte Administrateur intégré, connu de tous et visé en premier par les attaques, reste désactivé.
- Snapshot `s1-installation-propre` juste après l'installation : point de retour vers un Windows propre en quelques secondes.
- Configuration de base ([`scripts/01-systeme.ps1`](scripts/01-systeme.ps1)) :

```powershell
Rename-Computer -NewName 'CTS-COM-03'
Set-TimeZone -Id 'Romance Standard Time'
Set-Service w32time -StartupType Automatic; Start-Service w32time
w32tm /resync
w32tm /query /status
```

- Windows Update : correctif de sécurité cumulatif de décembre 2026, .NET, signatures Defender et pilote VMware installés. Un correctif facultatif non lié à la sécurité est laissé de côté jusqu'à validation.
- Test réseau **couche par couche**, pour savoir exactement où chercher en cas de panne : `ipconfig` (adresse et passerelle), `ping 8.8.8.8` (Internet par IP), `nslookup www.google.com` (DNS), puis `ping www.google.com`.

---

## 3. Comptes et permissions

### Comptes et groupe ([`scripts/02-comptes.ps1`](scripts/02-comptes.ps1))

```powershell
$mdp = Read-Host 'Mot de passe' -AsSecureString   # jamais écrit en clair
New-LocalUser -Name 'lhaddad' -FullName 'Lina Haddad' -Password $mdp `
              -AccountExpires '2027-03-31 23:59'
New-LocalGroup -Name 'commerciaux'
Add-LocalGroupMember -Group 'commerciaux' -Member 'mberrada', 'cfontaine'
```

Les droits sont donnés au **groupe** plutôt qu'à chaque personne : plus simple à gérer quand quelqu'un arrive ou part. Le compte de la stagiaire se coupe tout seul à la fin du stage.

### ACL NTFS sur C:\Commercial ([`scripts/03-dossier-commercial.ps1`](scripts/03-dossier-commercial.ps1))

```powershell
icacls C:\Commercial /inheritance:r
icacls C:\Commercial /grant:r 'SYSTEM:(OI)(CI)F' 'Administrateurs:(OI)(CI)F' 'commerciaux:(OI)(CI)M'
```

| Abréviation | Signification |
|---|---|
| `F` | Contrôle total |
| `M` | Modification : lire, écrire, supprimer, mais pas changer les droits |
| `(OI)` | Object Inherit : s'applique aux fichiers du dossier |
| `(CI)` | Container Inherit : s'applique aux sous-dossiers |

Couper l'héritage fait disparaître le groupe `Utilisateurs` hérité de `C:\` : les comptes hors du service commercial n'ont plus aucun accès.

![ACL NTFS avec icacls](docs/captures/02-acl-ntfs-icacls.jpg)

### Tests d'accès croisés ([`scripts/04-tests-acces.ps1`](scripts/04-tests-acces.ps1))

- `cfontaine` crée `test.txt` dans `C:\Commercial`, `mberrada` le lit et le modifie.
- `lhaddad` reçoit **accès refusé** (`UnauthorizedAccessException`) sur `C:\Commercial` et sur `C:\Users\mberrada` : les profils personnels sont fermés aux autres utilisateurs.

![Accès refusé pour la stagiaire](docs/captures/03-test-acces-refuse.jpg)

### UAC : identifiants contre consentement

Depuis la session standard de `mberrada`, « Exécuter en tant qu'administrateur » déclenche une **invite d'identifiants** : il faudrait le mot de passe d'un administrateur, qu'il n'a pas. Pour `adm-it`, déjà administrateur, l'UAC affiche seulement une **invite de consentement** Oui/Non (Admin Approval Mode).

![Invite UAC pour un utilisateur standard](docs/captures/04-uac-utilisateur-standard.jpg)

---

## 4. Durcissement

### Stratégie de mots de passe

Réglée dans `secpol.msc > Stratégies de comptes` selon la politique de l'entreprise : **12 caractères minimum**, **complexité activée**, **verrouillage après 5 échecs** (pendant 10 minutes). Un mot de passe faible est bien refusé par `net user`.

### Pare-feu ([`scripts/05-pare-feu-rdp.ps1`](scripts/05-pare-feu-rdp.ps1))

```powershell
Set-NetFirewallProfile -Profile Domain, Private, Public -Enabled True -DefaultInboundAction Block
New-NetFirewallRule -DisplayName 'Bloquer Telnet 23' -Direction Inbound -Protocol TCP -LocalPort 23 -Action Block
```

Tout ce qui n'est pas autorisé par une règle est refusé en entrée. Telnet transmet tout en clair, mots de passe compris : il est bloqué par une règle explicite.

![Pare-feu et règle Telnet](docs/captures/05-pare-feu-telnet.jpg)

### Bureau à distance

- Activé (`fDenyTSConnections = 0`) avec la règle de pare-feu 3389/tcp.
- **NLA** activée (`UserAuthentication = 1`) : il faut s'authentifier avant même d'obtenir l'écran de connexion.
- Seul `adm-it` figure dans le groupe *Utilisateurs du Bureau à distance*. Connexion testée depuis la machine hôte avec `mstsc`.

### Defender et audit ([`scripts/07-defender-audit.ps1`](scripts/07-defender-audit.ps1))

```powershell
Update-MpSignature
Get-MpComputerStatus
auditpol /set /subcategory:"Ouvrir la session" /failure:enable
Get-WinEvent -FilterHashtable @{ LogName = 'Security'; Id = 4625 } -MaxEvents 1
```

Après un échec de connexion volontaire sur `mberrada`, l'événement **4625** (Logon Type 2, mot de passe incorrect) apparaît dans le journal Sécurité : de quoi repérer quelqu'un qui essaie de deviner un mot de passe.

![Événement 4625](docs/captures/07-audit-event-4625.jpg)

### BitLocker ([`scripts/08-bitlocker.ps1`](scripts/08-bitlocker.ps1))

```powershell
manage-bde -on C: -UsedSpaceOnly -SkipHardwareTest -RecoveryPassword
Get-BitLockerVolume -MountPoint C:
```

Deux protecteurs : le **TPM**, qui déverrouille le disque au démarrage tant que la chaîne de démarrage n'a pas changé, et un **mot de passe de récupération** de 48 chiffres. La clé de récupération est sauvegardée **hors de la VM** : si le TPM bloque (changement de matériel ou de firmware), une clé enfermée sur le disque chiffré rendrait toutes les données irrécupérables. Elle n'apparaît dans aucune capture de ce dépôt.

![BitLocker](docs/captures/08-bitlocker.jpg)

---

## 5. Service intranet IIS

[`scripts/06-iis-intranet.ps1`](scripts/06-iis-intranet.ps1)

```powershell
Enable-WindowsOptionalFeature -Online -FeatureName IIS-WebServerRole -All
Set-Service W3SVC -StartupType Automatic
```

La page par défaut est remplacée par « Intranet Contoso - CTS-COM-03 ». Le service W3SVC démarre automatiquement et la règle *World Wide Web (HTTP-entrant)* est active. Depuis la machine hôte, `Test-NetConnection 192.168.92.130 -Port 80` réussit et la page s'affiche dans le navigateur à travers le NAT.

![Intranet IIS](docs/captures/06-iis-intranet.jpg)

---

## 6. Validation

Après un redémarrage complet, tout l'état est contrôlé en un seul bloc PowerShell ([`scripts/09-verification.ps1`](scripts/09-verification.ps1)) : profils de pare-feu, services W3SVC et WinDefend, BitLocker, ACL de `C:\Commercial` et groupes. Puis snapshot `s2-poste-conforme`, l'état livrable du poste.

![Contrôle après redémarrage](docs/captures/01-etat-final-apres-redemarrage.jpg)

---

## 7. Problèmes rencontrés

| Problème | Cause | Solution |
|---|---|---|
| BitLocker refusait de démarrer | L'ISO d'installation était encore monté dans le lecteur DVD virtuel | Éjection de l'ISO, puis recréation des protecteurs |
| Intranet injoignable depuis l'hôte | Le VPN de la machine hôte coupait la route vers le réseau NAT de la VM | VPN coupé le temps du test |
| Horloge non synchronisée | Service `w32time` arrêté | Démarrage automatique + `w32tm /resync` |
| Defender affiché désactivé | Plateforme Defender en cours de mise à jour | Revenu actif après le redémarrage de Windows Update |

---

## 8. Checklist de conformité

La checklist complète, avec la commande et la justification de chaque point, est dans [CHECKLIST.md](CHECKLIST.md). La version PDF rendue, avec toutes les captures brutes, est ici : [LAVIGNE_Adrien_Checklist_CTS-COM-03.pdf](docs/LAVIGNE_Adrien_Checklist_CTS-COM-03.pdf).

| N° | Point de contrôle | État |
|---|---|---|
| 1 | VM : 2 vCPU, 4 Go, 64 Go, TPM virtuel, NAT | ✅ |
| 2 | Snapshot `s1-installation-propre` avec description | ✅ |
| 3 | Nom de l'ordinateur CTS-COM-03 | ✅ |
| 4 | Fuseau horaire Paris et horloge synchronisée | ✅ |
| 5 | Windows Update vérifié et à jour | ✅ |
| 6 | Réseau : adresse, passerelle, Internet par IP, DNS | ✅ |
| 7 | `adm-it` administrateur, Administrateur intégré désactivé | ✅ |
| 8 | `mberrada` utilisateur standard | ✅ |
| 9 | `lhaddad` hors groupe métier, expire le 31/03/2027 | ✅ |
| 10 | Groupe `commerciaux` (mberrada, cfontaine) | ✅ |
| 11 | `C:\Commercial` : héritage coupé, droits conformes, tests croisés | ✅ |
| 12 | Profils personnels fermés aux autres utilisateurs | ✅ |
| 13 | Mots de passe : 12 caractères, complexité, verrouillage à 5 échecs | ✅ |
| 14 | Pare-feu 3 profils, entrant bloqué, HTTP autorisé, Telnet bloqué | ✅ |
| 15 | RDP avec NLA réservé à adm-it, testé depuis l'hôte | ✅ |
| 16 | Intranet IIS actif au démarrage et joignable depuis l'hôte | ✅ |
| 17 | Defender actif et à jour, audit des échecs de connexion | ✅ |
| 18 | C: chiffré par BitLocker, clé de récupération hors de la VM | ✅ |
| 19 | Tout reste conforme après redémarrage, snapshot `s2-poste-conforme` | ✅ |

**Reste à faire avant livraison réelle :** transmettre son mot de passe à l'utilisateur de façon sécurisée avec changement obligatoire à la première connexion, ranger la clé BitLocker dans le coffre de la DSI, installer le correctif facultatif après validation, supprimer le fichier de test, suivre la fin du compte stagiaire.

---

## 9. Contenu du dépôt

```
.
├── README.md
├── CHECKLIST.md          Checklist de conformité remplie (19 points)
├── docs/
│   ├── LAVIGNE_Adrien_Checklist_CTS-COM-03.pdf   Checklist rendue (PDF)
│   └── captures/           Captures annotées des preuves
└── scripts/                Commandes PowerShell utilisées, regroupées par étape
    ├── 01-systeme.ps1
    ├── 02-comptes.ps1
    ├── 03-dossier-commercial.ps1
    ├── 04-tests-acces.ps1
    ├── 05-pare-feu-rdp.ps1
    ├── 06-iis-intranet.ps1
    ├── 07-defender-audit.ps1
    ├── 08-bitlocker.ps1
    └── 09-verification.ps1
```

Les scripts reprennent les commandes passées pendant le projet, réorganisées par étape et commentées. Ils sont prévus pour un Windows 11 en français (noms de groupes localisés) et se lancent depuis un PowerShell administrateur, sauf `04-tests-acces.ps1` qui se lance dans la session de chaque utilisateur. **Aucun mot de passe ni clé de récupération n'est stocké dans ce dépôt** : les mots de passe sont saisis au clavier avec `Read-Host -AsSecureString`.

Contoso Technologies Services, ses collaborateurs et ses documents internes sont fictifs : ils font partie du scénario pédagogique.

---

**Adrien Lavigne** · Bachelor 1 Informatique, Ynov Sophia · [GitHub](https://github.com/ADsansGluten)
