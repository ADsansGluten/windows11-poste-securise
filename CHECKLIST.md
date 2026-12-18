# Checklist de conformité CTS-DSI-004

Checklist remplie et rendue pendant l'évaluation, reprise ici en Markdown. Pour chaque point : l'état (C = conforme, NC = non conforme), la commande ou l'écran de vérification, et la preuve.

| Poste | Technicien | Date |
|---|---|---|
| CTS-COM-03 | Adrien Lavigne | 18/12/2026 |

**Résultat : 19 points conformes sur 19.**

📄 Version PDF rendue, avec les captures brutes : [LAVIGNE_Adrien_Checklist_CTS-COM-03.pdf](docs/LAVIGNE_Adrien_Checklist_CTS-COM-03.pdf)

## Virtualisation et système

### 1. VM nommée CTS-COM-03 : 2 vCPU, 4 Go de RAM, disque de 64 Go, TPM virtuel, carte réseau en NAT

**État : ✅ Conforme**

VMware > Paramètres de la VM > Matériel : 2 processeurs, 4 Go de RAM, disque de 64 Go, TPM présent, carte réseau en NAT.

J'ai choisi NAT car la VM peut aller sur Internet en passant par la machine hôte, pour faire les mises à jour, sans être visible sur le réseau de l'entreprise. En Bridged, elle serait directement sur le réseau de l'entreprise, et en Host-only, elle n'aurait pas Internet.

Le TPM est une puce de sécurité. Windows 11 en a besoin pour s'installer et pour garder les clés de chiffrement, par exemple pour BitLocker.

### 2. Snapshot « s1-installation-propre » pris après l’installation, avec une description

**État : ✅ Conforme**

VMware > VM > Snapshot > Gestionnaire de snapshots. Le snapshot s1-installation-propre a été pris juste après l'installation, avec une description (date et contenu).

Il sert de point de retour : si une configuration se passe mal plus tard, on peut revenir à un Windows propre en quelques secondes au lieu de tout réinstaller.

### 3. Nom de l’ordinateur CTS-COM-03

**État : ✅ Conforme**

Commande hostname dans PowerShell : le poste s'appelle bien CTS-COM-03, comme le demande la charte de nommage CTS-DSI-001.

Renommé avec Rename-Computer -NewName CTS-COM-03, puis redémarrage.

### 4. Fuseau horaire Paris (Romance Standard Time) et horloge synchronisée

**État : ✅ Conforme**

Fuseau réglé avec Set-TimeZone -Id "Romance Standard Time" et vérifié avec Get-TimeZone (Paris, UTC+1).

Le service de temps w32time était arrêté : je l'ai passé en démarrage automatique puis lancé, et j'ai forcé une synchro avec w32tm /resync. w32tm /query /status montre une synchro réussie avec time.windows.com.

Une horloge juste est importante pour les journaux d'événements et pour l'authentification.

### 5. Windows Update vérifié : mises à jour recherchées et installées (ou en cours, état documenté)

**État : ✅ Conforme**

Paramètres > Windows Update : recherche faite, puis installation des mises à jour (correctif de sécurité 2026-12 KB5143579, .NET, signatures Defender, outil de suppression de logiciels malveillants, pilote VMware) et redémarrage.

Nouvelle vérification à 12:04 : « Vous êtes à jour ». Seul un correctif facultatif non lié à la sécurité (KB5143899) est proposé : on ne l'installe pas sur un poste de production avant de l'avoir testé.

### 6. Accès réseau : adresse, passerelle, Internet par adresse IP et résolution de noms

**État : ✅ Conforme**

Test du réseau étape par étape dans PowerShell.

1) ipconfig : le poste a l'adresse 192.168.92.130/24 donnée par le DHCP du NAT VMware, avec la passerelle 192.168.92.2.

2) ping 8.8.8.8 : réponses OK, donc on sort bien sur Internet par adresse IP.

3) nslookup www.google.com : le DNS (192.168.92.2) répond, donc la résolution de noms marche.

4) ping www.google.com : le nom est traduit en IP et ça répond.

On teste dans cet ordre pour savoir exactement quelle couche pose problème si quelque chose ne marche pas.

## Comptes et permissions

### 7. Compte d’administration nominatif adm-it, membre du groupe Administrateurs ; compte Administrateur intégré désactivé

**État : ✅ Conforme**

J'ai créé un compte local nominatif adm-it pour administrer le poste. Il est local car la politique de l'entreprise interdit les comptes Microsoft, et le poste ne dépend donc pas d'Internet pour se connecter. Il est nominatif car on sait qui fait quoi sur le poste. Cela permet aussi de désactiver le compte Administrateur intégré, que tout le monde connaît et que les pirates essaient en premier.

Get-LocalGroupMember Administrateurs : seuls adm-it et Administrateur sont membres. Get-LocalUser : le compte Administrateur est Enabled = False, donc désactivé.

### 8. Compte mberrada créé selon la charte, utilisateur standard (aucun droit d’administration)

**État : ✅ Conforme**

Compte mberrada créé avec New-LocalUser (nom complet Malik Berrada, description chargé d'affaires), selon la charte : initiale du prénom + nom. Il est seulement dans Utilisateurs et commerciaux, pas dans Administrateurs : c'est un utilisateur standard, pour respecter le moindre privilège.

Test depuis la session mberrada : Terminal (administrateur) affiche une demande d'identifiants UAC. Il faut taper le mot de passe d'un admin, ce que mberrada n'a pas : il ne peut donc pas faire d'action d'administration. adm-it, lui, voit seulement une demande de consentement (Oui/Non), car il est déjà administrateur : l'UAC lui demande juste de confirmer.

![Preuve du point 8](docs/captures/04-uac-utilisateur-standard.jpg)

### 9. Compte stagiaire lhaddad créé, hors du groupe métier, expirant le 31/03/2027

**État : ✅ Conforme**

Compte lhaddad créé avec -AccountExpires "2027-03-31 23:59". net user lhaddad montre que le compte expire le 31/03/2027 (heure affichée en UTC) et qu'il est seulement dans Utilisateurs, pas dans commerciaux : la stagiaire n'a pas accès aux dossiers clients. Le compte se coupera tout seul à la fin du stage.

### 10. Groupe local commerciaux contenant mberrada et cfontaine

**État : ✅ Conforme**

Groupe créé avec New-LocalGroup commerciaux, puis Add-LocalGroupMember. Get-LocalGroupMember commerciaux : il contient mberrada et cfontaine. On donne les droits au groupe plutôt qu'à chaque personne : c'est plus simple à gérer quand quelqu'un arrive ou part.

### 11. Dossier C:\Commercial : héritage coupé, droits conformes à la fiche ; accès croisés testés

**État : ✅ Conforme**

Dossier créé, héritage coupé avec icacls /inheritance:r (le groupe Utilisateurs hérité de C:\ disparaît), puis /grant:r pour SYSTEM et Administrateurs en F, et commerciaux en M.

Lecture de icacls : F = contrôle total ; M = modification (lire, écrire, supprimer, mais pas changer les droits) ; (OI) = s'applique aux fichiers dedans ; (CI) = s'applique aux sous-dossiers.

Tests croisés : cfontaine crée test.txt, mberrada le lit et le modifie, lhaddad reçoit « accès refusé ». C'est le moindre privilège : chacun n'a que ce dont il a besoin.

![Preuve du point 11](docs/captures/02-acl-ntfs-icacls.jpg)

### 12. Profils personnels fermés aux autres utilisateurs (lhaddad n’ouvre pas C:\Users\mberrada)

**État : ✅ Conforme**

Par défaut, Windows protège chaque dossier de profil (C:\Users\nom) : seuls l'utilisateur, SYSTEM et les administrateurs y ont accès.

Test : depuis la session lhaddad, Get-ChildItem C:\Users\mberrada renvoie « accès refusé ».

![Preuve du point 12](docs/captures/03-test-acces-refuse.jpg)

## Sécurisation

### 13. Stratégie locale : mots de passe de 12 caractères minimum avec complexité, verrouillage après 5 échecs ; mot de passe faible refusé

**État : ✅ Conforme**

Réglé dans secpol.msc > Stratégies de comptes, selon la politique CTS-DSI-002 : 12 caractères minimum et complexité activée (majuscules, minuscules, chiffres, symboles), compte verrouillé 10 minutes après 5 essais ratés, pour bloquer les attaques qui testent plein de mots de passe.

Test : un mot de passe faible de 6 caractères est refusé par net user, car le mot de passe ne respecte pas la stratégie. La règle fonctionne.

Autre preuve : en changeant le mot de passe de cfontaine, Windows a refusé un mot de passe qui contenait le prénom de l'utilisatrice (erreur InvalidPassword), car la complexité interdit d'utiliser son nom.

### 14. Pare-feu Windows actif sur les 3 profils, entrant bloqué par défaut, HTTP (80/tcp) autorisé, Telnet (23/tcp) bloqué par une règle explicite

**État : ✅ Conforme**

Get-NetFirewallProfile : le pare-feu est actif sur les 3 profils (Domaine, Privé, Public), avec l'entrant bloqué par défaut (forcé avec Set-NetFirewallProfile -DefaultInboundAction Block). Seul ce qui est autorisé peut entrer.

HTTP 80 : la règle « World Wide Web (HTTP-entrant) » ajoutée par IIS est active et autorise le site intranet.

Telnet 23 : j'ai créé une règle « Bloquer Telnet 23 » (entrant, TCP 23, bloquer), car Telnet envoie tout en clair, mots de passe compris.

![Preuve du point 14](docs/captures/05-pare-feu-telnet.jpg)

### 15. Bureau à distance activé avec authentification NLA, réservé à adm-it ; connexion testée depuis l’hôte

**État : ✅ Conforme**

Bureau à distance activé (fDenyTSConnections = 0), avec la règle de pare-feu « Bureau à distance » (TCP 3389).

NLA activée (UserAuthentication = 1) : il faut s'identifier avant même d'arriver sur l'écran de connexion, ce qui protège le poste contre certaines attaques.

Seul adm-it est dans le groupe Utilisateurs du Bureau à distance ; les comptes métier n'y sont pas et ne peuvent pas se connecter à distance.

Test depuis la machine hôte avec mstsc vers 192.168.92.130, compte CTS-COM-03\adm-it : la session s'ouvre.

### 16. Intranet IIS actif au démarrage, page « Intranet Contoso - CTS-COM-03 » joignable depuis l’hôte

**État : ✅ Conforme**

IIS installé avec Enable-WindowsOptionalFeature (IIS-WebServerRole). La page par défaut a été remplacée par un index.html « Intranet Contoso - CTS-COM-03 » dans C:\inetpub\wwwroot.

Le service W3SVC est en cours d'exécution et en démarrage automatique, donc le site revient tout seul après un redémarrage.

Test depuis la machine hôte : Test-NetConnection sur le port 80 réussi, et la page s'affiche dans le navigateur à l'adresse http://192.168.92.130.

Remarque : le VPN de la machine hôte bloquait au début l'accès au réseau de la VM ; il a fallu le couper pour faire le test.

![Preuve du point 16](docs/captures/06-iis-intranet.jpg)

### 17. Microsoft Defender actif et à jour ; audit des échecs d’ouverture de session activé

**État : ✅ Conforme**

Defender : Update-MpSignature puis Get-MpComputerStatus. L'antivirus et la protection en temps réel sont actifs, avec des signatures du jour (version 1.467.56.0). Avant le redémarrage des mises à jour, Defender apparaissait désactivé, car sa plateforme était en cours de mise à jour ; après le redémarrage, tout est revenu.

Audit : auditpol /set /subcategory:"Ouvrir la session" /failure:enable. Je me suis volontairement trompé de mot de passe sur mberrada, et l'événement 4625 apparaît dans le journal Sécurité (11:17:19, compte mberrada, mot de passe incorrect). Ça permet de repérer quelqu'un qui essaie de deviner un mot de passe.

![Preuve du point 17](docs/captures/07-audit-event-4625.jpg)

### 18. Disque système C: chiffré par BitLocker, clé de récupération sauvegardée hors de la VM

**État : ✅ Conforme**

Chiffrement de C: avec BitLocker (manage-bde -on C: -UsedSpaceOnly -SkipHardwareTest -RecoveryPassword) : un protecteur TPM, qui déverrouille le disque tout seul au démarrage si le PC n'a pas été modifié, et un mot de passe de récupération de 48 chiffres.

Une première tentative avait échoué, car l'ISO d'installation était encore dans le lecteur DVD ; j'ai éjecté l'ISO puis recréé les protecteurs.

Get-BitLockerVolume : FullyEncrypted, protection On, 100 %.

La clé de récupération est sauvegardée dans un fichier sur la machine hôte, donc hors de la VM. Elle ne doit jamais rester seulement sur le disque chiffré : si le TPM bloque, par exemple après un changement de matériel ou de BIOS, on aurait besoin de la clé pour ouvrir le disque, mais elle serait enfermée dedans, et toutes les données seraient perdues.

![Preuve du point 18](docs/captures/08-bitlocker.jpg)

## Validation

### 19. Tous les points ci-dessus restent conformes après redémarrage ; snapshot « s2-poste-conforme » pris

**État : ✅ Conforme**

Après un redémarrage complet, j'ai tout revérifié d'un coup en PowerShell : tout est resté en place. La page intranet s'affiche toujours depuis l'hôte.

Snapshot s2-poste-conforme pris ensuite, avec une description : c'est l'état « livrable » du poste, sur lequel on peut revenir.

![Preuve du point 19](docs/captures/01-etat-final-apres-redemarrage.jpg)

## Conclusion du technicien

Les 19 points de la checklist sont conformes : le poste CTS-COM-03 peut être livré à Malik Berrada. Il reste à :

- lui donner son mot de passe de façon sécurisée et l'obliger à le changer à la première connexion ;
- ranger la clé de récupération BitLocker dans le coffre de la DSI (pas seulement dans un fichier texte) ;
- installer le correctif facultatif KB5143899 après validation ;
- supprimer le fichier test.txt de C:\Commercial ;
- prévoir la désactivation du compte lhaddad, qui expire de lui-même le 31/03/2027.

---

Contoso Technologies Services et ses collaborateurs sont fictifs : ils font partie du scénario de l'évaluation.
