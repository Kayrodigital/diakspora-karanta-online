# Karanta V3 · L2.10.2 · Correctifs intégrés et migration rejouée · 21 décembre 2026

**La branche intégrée passe la recette locale. Production inchangée, aucun commit ni push, bascule soumise à décision séparée.**
- Périmètre : correctif_interface.patch appliqué et complété (titre « Connexion QA », FAQ, nom de l'application installée, rubrique Révision sans contenu masquée). Les deux correctifs SQL sont dans ops/l2102/migration_sequence.sh, séquence unique ; identifiants_front.sql donne les variables du site.
- Tests sur une copie neuve de la sauvegarde : totaux conformes, 10 suites de droits PASS, 9 textes élève et 12 ressources professeur, 67 vidéos, liens de l'accueil V3 aux identifiants importés, refus entre familles et hors organisation, « Lettres » et « L'eau pure » corrigés, « L'intention » restée archivée.
- E-mails de report vérifiés dans Mailpit avec la vraie fonction d'envoi : avis, rappel au nouvel horaire, annulation, sans doublon ni lien de salle.
- Retour à 0e21005 puis reprise de la V3 : écritures V3 identiques. Limite : un lien de direct ressaisi dans l'ancien site devient visible des mineurs et leur est envoyé par e-mail. Procédure dans ops/l2102/RETOUR_ARRIERE.md.
- Non testés : SMTP réel, Brevo réel, APP_URL de production, tâches planifiées, téléphone physique, écoute Majliss, paiement. Liste et critères : ops/l2102/RECETTE_FINALE.md.
- Prochaine action : relire et committer la branche, puis décider de la bascule avec une sauvegarde fraîche.

# Karanta V3 · L2.10.2 · Recette finale locale et retour arrière · 21 décembre 2026 (étape précédente)

**Candidat V3 tel quel : NON. Avec les trois correctifs joints : OUI en local. Production inchangée, bascule soumise à décision séparée.**
- Retour arrière testé : l'ancienne interface (0e21005, déploiement en service) fonctionne sur la base migrée après retour_interface.sql, sans perdre les écritures V3. Reprise de la V3 testée. Voir ops/l2102/RETOUR_ARRIERE.md.
- Trois défauts trouvés, correctifs testés : textes de classe masqués (correctif_textes_classe.sql), liens Nahou/Tajwid morts et mentions QA (correctif_interface.patch, non appliqué au code), direct reporté sans e-mail (correctif_report_email.sql).
- PASS : 67 vidéos en visiteur, suivi, Auth avec Mailpit, 10 suites de droits, professeur sans pouvoir sur Nahou/Tajwid, quiz historiques, Storage, ordinateur et mobile. Détail et éléments non testés : ops/l2102/RECETTE_FINALE.md.
- Ordre imposé : migrer, relire les identifiants importés, puis construire le site. Ils changent à chaque import.
- Prochaine action : intégrer les trois correctifs, puis décider de la bascule avec sauvegarde fraîche, essai SMTP réel et essai sur téléphone.

# Karanta V3 · L2.10.2 · Restauration réelle et recette locale · 21 décembre 2026

**Restauration vérifiée et migration rejouée sur copie locale. Production inchangée, bascule soumise à décision séparée.**
- Sauvegarde du 21/12/2026 restaurée sans Docker (Supabase CLI native, PG 17.12, 127.0.0.1) par ops/l2102/restore_native.sh : supabase_admin, base neuve détenue par postgres, transaction unique, arrêt à la première erreur. 120 tables et 3 465 lignes identiques à l'archive. 2 037 objets, 1 986 identiques ; les 51 écarts sont des droits de fonctions d'extensions, détenues par supabase_admin au lieu de postgres.
- 19 entrées exclues : pg_cron et schéma cron, dont 2 tâches planifiées. Les 2 secrets Vault sont présents mais indéchiffrables hors du projet d'origine. Ils servent aux notifications de direct : à recréer lors d'une reprise réelle.
- Migration exécutée sous postgres (pas en superutilisateur) et validée sur la copie : 11 RPC invoker, 23 tables privées RLS sans droit web, 67 vidéos (57+5+5), professeur unique affecté à la classe unique avec publication. Historique intact : seule la ligne de la classe est modifiée.
- PASS sur la copie, transactions annulées (rehearse_native.py) : isolation familles/organisations, permissions, study, l242, l242_access, l26, l28, l282, l29, l291. Suite d'isolation éprouvée par failles volontaires. l26 utilise un quiz rendu éligible pour le test.
- Non exécuté : l25 (aucun enregistrement Majliss en production) et l27 (fixtures audio). Connexion réelle, SMTP, Storage, Edge Functions, front et retour arrière non testés.
- Constats : la portée du professeur couvre Al-Akhdari et la lecture arabe, pas Nahou ni Tajwid. Aucun quiz enregistré pour les exercices V3. La politique historique lesson_notes_insert_own compare lesson.organization_id à lui-même ; kv3_note_org corrige ce défaut.
- Prochaine action : décision de mise en production, précédée d'une sauvegarde fraîche et d'un retour arrière préparé.

# Karanta V3 · L2.10.2 · Tranche 2 · 20 décembre 2026

**11/11 services candidats testés en QA, 0/11 déployés en production. Aucune suppression.**
- Portage des 8 RPC restantes, classes et droits du professeur, exercices, rappels, administration, protection des notes, Majliss et ressources. Affectation du professeur actif unique autorisée avec publication pour la classe active unique, répétée en QA sur classe fictive. Aucune nouvelle affectation réelle.
- 11 suites SQL QA et affectation réussies en transaction annulée. Contrôles de séparation des environnements, cache PWA et notifications réussis. Base synthétique de 79 tables restaurée localement puis 11 RPC invoker et 23 tables privées avec RLS installées. Confirmation par lecture seule des 57 vidéos, 3 comptes, 1 note et 1 progression en production.
- Aperçu Vercel du commit 95d579e READY, réponses HTTP 200 sur /presentation, /v3 et /v3/connexion?invitation=1. TypeScript ciblé validé. Ce contrôle ne teste pas l'authentification.
- Recette complémentaire réussie pour un utilisateur membre de deux organisations. Impossible d'associer une note à une leçon de l'autre organisation. Contrôle positif de l'absence de droits directs des rôles web sur les tables kv3 et du mode invoker des RPC. Après annulation, aucune classe ou organisation de test persistante. Le contrôle de restauration rétablit le chemin de recherche SQL après import.
- Sauvegarde réelle non réalisée, répétition Docker préparée, voir ops/l2102/README.md. Quatre avertissements de sécurité Supabase à examiner. Aucun quiz ou audio QA publié. Configuration front de production préparée et désactivée, liens de la landing par environnement. Restent restauration réelle, contrôle des droits et des associations pédagogiques, Auth/SMTP, recette sur appareil et bascule. Conserver QA, karanta-nouveau et Sabougnouma.

# Karanta V3 · L2.10.2 · Consolidation — tranche 1 · 20 décembre 2026

**GO pour les candidats testés en QA ; NO-GO production et suppression.** Branche feat/karanta-v3-l2102 issue de feat/karanta-v3-l2101. Aucun changement de production.

- Organisation DIAKSPORA : conserver Karanta comme cible et Karanta QA jusqu'au GO ; karanta-nouveau inactif à inspecter/exporter ; Sabougnouma intact.
- Tableau de bord : Free Plan ne comprend aucune sauvegarde de projet. Script d'export local préparé, syntaxe vérifiée ; aucun dump réel ni restauration vérifiée (outils CLI et connexion directe indisponibles).
- 3/11 services candidats adaptés dans ops/l2102 : étude/reprise et questions, retours bêta, invitations confirmées. Pas de fixtures ni pilot QA, nouveaux objets privés RLS, wrappers invoker. PASS cinq recettes transactionnelles (L292, L242, accès étude, feedback, invitations/replay). Les trois services ne sont pas installés en production. Absence des nouvelles tables après rollback, 8 comptes QA inchangés.
- Production relue : 3 comptes, 1 note, 1 progression, 57 vidéos historiques compatibles avec le filtre étude. Préflight négatif (11 RPC manquantes, 10 vidéos à importer). Garde QA PASS. Prochaine tranche : portage des 8 RPC restantes, vérification permissions notes/ressources, Majliss, sauvegarde vérifiée et répétition isolée complète. Ne pas supprimer avant migration et retour arrière vérifiés.

# Karanta V3 · L2.10.1 · Préparation production et film · 20 décembre 2026

**GO pour la recette du film et du catalogue en QA ; NO-GO pour la bascule production.** Branche feat/karanta-v3-l2101, issue de feat/karanta-v3-landing.

- Deux films Higgsfield de 12 secondes réalisés (16:9 et 9:16), 84 crédits chacun, budget autorisé de 168 crédits respecté. Visuels 3D semi-réalistes, sans son. Encodages web H.264 (1,11 Mo et 0,75 Mo), chargement conditionnel, lecture en boucle et bouton pause, affiche statique de secours. Recette Chromium locale réussie sur sept largeurs, avec mouvement réduit, économie de données, connexion lente et erreur média.
- Décisions confirmées : conserver le plan Supabase actuel ; autoriser la diffusion gratuite des dix vidéos Nahou/Tajwid via YouTube en production après migration sécurisée.
- Catalogue : scripts candidats import brouillon et publication des 10 vidéos autorisées, testés sur organisation synthétique QA dans des transactions annulées. Relance sans doublon, accès anonyme refusé aux brouillons puis autorisé aux 10 ressources publiées, données historiques intactes, aucune donnée synthétique résiduelle. Voir ops/l2101/README.md.
- Inventaire de portage V3 : 43 fonctions QA dont 11 publiques, 21 tables privées avec RLS ; références QA à remapper. Production préflight négatif : 11 RPC manquantes, 2 livres absents. Aucune écriture production ; 3 comptes, 1 note, 1 progression, 57 vidéos historiques recensées.
- Reste à préparer : environnement isolé sans surclassement, sauvegarde/restauration vérifiée, portage des services et RLS, tests d'authentification réels, recette mobile physique et validation visuelle du film ; bascule uniquement après GO. Stripe et hébergement Premium différés.

# Karanta V3 · Landing de présentation · 20 décembre 2026

Branche dédiée feat/karanta-v3-landing à partir de L2.10. Nouvelle route /presentation, indépendante de l'accueil applicatif. QA seulement ; aucune bascule de production.

- Vitrine mobile-first, illustrations Higgsfield validées, palette et typographies V3. Hero à parallaxe légère, récit en trois tableaux au scroll, progression de lecture, catalogue 67 vidéos, vidéo réelle de l’Imam Ba chargée à la demande, parcours interactifs, aperçu maquette V3, Majliss, FAQ et accès sur invitation.
- Liens des trois formations résolus en lecture seule dans Supabase QA ; création de compte toujours soumise au circuit existant. Aucune modification Supabase, aucun formulaire de collecte ni vidéo promotionnelle payante générée.
- Recette visuelle et automatisée Chromium sur sept largeurs, gestion du mouvement réduit, navigation et interactions ; réseau YouTube simulé pour le test de l'intégration. Lecture physique et activation d'un véritable invité à valider. Voir qa/LANDING_RECIPE.md pour la recette et le découpage du futur film.
- Direction visuelle de la landing V3 validée explicitement par Aboubacar le 20 décembre 2026. Prévisualisation Vercel READY au commit 028cf5b6d34e62839c699eef87efcc3f02409c5c ; /presentation, 3 fiches cours et route invitation répondent HTTP 200. Conserver cette version de référence.
- À finaliser : film d'ouverture (aucune génération payante autorisée par cette seule validation), mentions légales, SEO/domaine réel et raccord des liens lors du portage production. L2.10.1 reste NO-GO jusqu'à migration des services V3 et sauvegarde vérifiée.

# Karanta V3 · L2.10 · Stabilisation bêta · 20 décembre 2026

Branche feat/karanta-v3-l210 issue de feat/karanta-v3-l292. QA uniquement. **GO technique QA ciblé ; NO-GO production.**

- Catalogue : 67 vidéos gratuites (57 Al-Akhdari, 5 Nahou, 5 Tajwid). Le livre fictif est masqué dans le catalogue V3 ; données de recette conservées. Les 10 nouvelles ressources de Nahou/Tajwid sont recensées dans un manifeste de portage sans comptes utilisateurs.
- Protection de déploiement : la route V3 et le client dédié refusent le domaine de production et le ciblage production ; seuls localhost et les URLs de prévisualisation Vercel du projet sont autorisés.
- PASS 10 suites SQL transactionnelles : L2.9.2 vidéos/notes/progression, L2.8.2 invitations/replays, L2.9 retours, L2.4.2 accès, L2.4.2 classes, L2.6 exercices, L2.8 administration, L2.9.1 profils, L2.5 Majliss, L2.7 notifications. Aucune écriture de recette persistante. PASS cache PWA, payload push, contrôle de domaine et typecheck ciblé.
- Production auditée en lecture seule : 3 comptes réels, 1 note, 1 progression, 57 vidéos Al-Akhdari, livre de lecture arabe existant. Organisation et identifiants distincts ; 11 RPC V3 manquantes, 21 tables privées QA à porter, deux livres absents. Préflight production négatif. Sauvegarde/restauration non vérifiée indépendamment.
- Plan de portage non destructif dans ops/L210_PRODUCTION.md ; garde SQL dans ops/l210_production_readiness.sql ; catalogue autorisé QA dans ops/l210_catalogue_manifest.json. Ne pas appliquer les migrations QA brutes à la production, ni promouvoir le candidat connecté à QA.
- Restent à valider en conditions réelles : connexion administrateur/testeurs, destination finale des e-mails de confirmation/récupération, lecture YouTube sur appareils physiques, sept thèmes précis à confirmer par le professeur. Stripe et migration vidéo payante différés.

Suite : portage des services V3, répétition isolée et sauvegarde vérifiée, puis recette de production et bascule uniquement si les critères sont satisfaits. Aucun changement de production.

# Karanta V3 · L2.9.2 · Intégration de huit cours vidéo · 20 décembre 2026

Branche feat/karanta-v3-l292 issue de audit/karanta-v3-l291. QA uniquement. 67 vidéos gratuites disponibles (57 Al-Akhdari, 5 Nahou, 5 Tajwid).

- Huit leçons/séances/ressources YouTube ajoutées dans les deux livres existants, chacune dans l'ordre de 2 à 5. Nouveau chapitre de suite par livre, identifiants et contenus des deux premières leçons conservés, instantanés équipe synchronisés et versionnés. Diffusion gratuite QA autorisée, téléchargement désactivé.
- Titres français-arabe numérotés d'après les titres source. Iqlab explicitement identifié ; les sept autres nouvelles vidéos n'ont pas de description détaillée, leurs thèmes précis restent à confirmer par l’enseignant. Durées YouTube réelles, aucun quiz ni règle religieuse inventés.
- Les dix vidéos ont un statut YouTube OK et playableInEmbed=true ; les dix miniatures JPEG HTTP 200. Le lecteur utilise désormais la miniature officielle avant le clic, garde le démarrage/reprise, le lien YouTube de secours et la sauvegarde de position.
- PASS qa/l292_check.sql : 67 vidéos, 5+5, premières séances préservées, lecture anonyme gratuite, position, progression, note privée, refus de lecture tiers ; transaction annulée. PASS typecheck et contrôles cache/push. Chromium local en 320/390/768/1440 avec lecteur/API simulés : miniature, reprise et sauvegarde. Lecture intégrale sur appareils réels non réalisée.
- PASS tests L2.4.2 accès gratuit/Premium, rôles, classes et droits de validation (ciblés sur la première séance Tajwid existante) et L2.6 exercices et répétition espacée ; transactions annulées.

Suite : recette visuelle de la bêta et L2.10. Aucun changement de production, de paiement ni de droits Premium.

# Karanta V3 · L2.9.1 · Recette des accès bêta · 20 décembre 2026

Branche audit/karanta-v3-l291 issue de feat/karanta-v3-l29. QA uniquement. Aucune modification du code applicatif ni de la production.

- SMTP QA opérationnel constaté en pratique : demande de récupération depuis la prévisualisation, message reçu à 15 h 32 (Europe/Paris) par le compte administrateur, expéditeur karanta@diakspora.com. Message de confirmation QA antérieur également présent. Console Supabase inaccessible sans connexion manuelle ; paramètres SMTP et liste des URL autorisées non inspectés ni modifiés.
- Le message contient un lien de suivi Brevo ; l'ouverture automatique de ce lien a été refusée par le contrôle de sécurité. Destination finale et changement de mot de passe non vérifiés. Vérifier manuellement le retour QA et envisager de désactiver le tracking des liens d'authentification uniquement si le réglage peut être isolé à la QA.
- Lien de partage Vercel sur l'alias de branche L2.9, durée 7 jours (expiration le 27 décembre 2026 à 15 h 36 Europe/Paris). Recette HTTP sans session Vercel : URL ordinaire 302, lien de partage 307 puis 200, catalogue 200 avec cookie, paramètre invitation conservé. Jeton de partage non versionné. Protection du projet inchangée.
- PASS qa/l291_check.sql : compte administrateur confirmé, accès aux RPC d'administration, trois profils de recette déjà actifs (élève, parent, professeur), accès propres à chaque rôle, refus admin et feedback, collecte de trois retours dans transaction annulée. Aucun retour de test ou nouvelle invitation persistante. PASS cache PWA et payload push.
- Aucun nouveau testeur réel invité (choix explicite de la recette fictive). La connexion réelle de l'administrateur et des trois profils via navigateur nécessite les identifiants existants ou une action de l'utilisateur ; ne pas réinitialiser leurs mots de passe sans nécessité. La réception des e-mails est constatée, la destination de confirmation/récupération et l'activation d'un véritable invité restent à valider avant élargissement.

# Karanta V3 · L2.9 · Préparation du pilote · 20 décembre 2026

Branche feat/karanta-v3-l29, QA uniquement. Objectif progressif de 10 à 20 adultes, cours YouTube gratuits conservés, monétisation reportée.

- Formulaire de retour connecté accessible depuis le pied de page, note, catégorie et commentaire. Aucun envoi de données personnelles d'enfants demandé. Maximum 5 retours par compte et par jour.
- Onglet Bêta dans l'administration : invitations en attente/acceptées, retours récents et état du traitement. Aucune identité de testeur affichée dans le registre des retours.
- Migration QA et recette SQL transactionnelle PASS (soumission, liste et changement d'état administrateur, refus non-membre et élève, quota, table privée).
- PASS TypeScript des composants ciblés et Chromium local avec API simulée (collecte, triage, responsive 320–1440). Aucun retour fictif persistant. Le contrôle initial QA compte zéro invitation et deux administrateurs confirmés.
- [Plan de recette et lancement par vagues](qa/L29_PILOTE.md). Réception réelle des courriels, configuration SMTP et URL de redirection QA, activation d'un véritable invité, connexion administrateur depuis Vercel et recette appareils physiques restent à confirmer. Aucun message envoyé automatiquement ni invitation créée sans adresse de testeur.

# Karanta V3 · L2.8.2 · Bêta gratuite · 20 décembre 2026

Branche dédiée feat/karanta-v3-l282. QA uniquement. Priorité au pilote gratuit, avec les vidéos YouTube existantes conservées. Stripe, hébergement vidéo Premium et parcours de vente reportés. Architecture pédagogique inchangée.

- Adresse administrateur confirmée dans la QA, rôle administrateur actif. Connexion unique par rôle, confirmation d’adresse, renvoi du message et récupération du mot de passe proposés. Comptes fictifs retirés du choix public, données de recette conservées.
- Invitations administratives pour élèves majeurs, valables 7 jours, activation après confirmation de l’adresse, révocation et journal. Message à copier manuellement. Aucun message envoyé automatiquement. Mineurs via profils familiaux existants.
- Replays des classes stockés côté privé, accessibles aux professeurs affectés et majeurs des classes actives, refus aux mineurs et aux âges inconnus. Le lien externe demeure partageable après accès.
- Résumé professeur et parent (planning, devoirs, retours), résumé professeur en français ou arabe RTL. Éditeur enseignant intégral bilingue et assistant IA hors de ce lot.

## Tests

- PASS migration et qa/l282_check.sql sur QA (transaction annulée) : invitations, accès refusés, confirmation exigée, activation unique, replay et contrôle d’âge.
- PASS TypeScript ciblé des écrans modifiés et Chromium local avec API simulée : inscription, demande de récupération, invitation, révocation, RTL, 320/390/768/1440 px. Ressources graphiques non servies dans la fixture. PASS contrôles cache PWA et push précédents. Recette SQL transversale relancée mais interrompue.
- À vérifier avant diffusion : connexion réelle du propriétaire depuis Vercel, réception des e-mails et retour sur la bonne URL QA, activation d’un testeur invité, recette sur appareils physiques. Pas de modification de la configuration de production ni d'envoi d'e-mail de test.

## Suite

Recette bêta sur prévisualisation indépendante, avec un premier élève majeur invité et le compte administrateur. Stabilisation et ouverture progressive avant la monétisation.

# Karanta V3 · L2.8.1 · 20 décembre 2026

[Audit transversal et critères de sortie](qa/L281_AUDIT.md). Vente réelle déconseillée. Droits administrateur vérifiés en transaction QA, confirmation de l’adresse et parcours navigateur à finaliser. Priorité au parcours Premium de bout en bout et à la recette des replays. Aucun code applicatif ni schéma modifié.

# Karanta V3 · L2.8 · Administration · 20 décembre 2026

Branche feat/karanta-v3-l28 issue du [L2.7](https://github.com/Kayrodigital/diakspora-karanta-online/blob/feat/karanta-v3-l27/PROJECT_STATUS.md). Périmètre QA uniquement. [Feuille de route](ROADMAP.md).

## Parcours

- Connexion QA puis /v3/equipe. Un propriétaire ou administrateur actif de l’organisation pilote voit le tableau, les livres, comptes, inscriptions, demandes de validation et le journal. Le professeur et l’assistant conservent leurs espaces existants.
- Comptes existants uniquement. Attribution du rôle élève et activation parent liée à une relation existante, suspension et reprise des rôles pédagogiques, accès assistant préaffecté. Protection des administrateurs, du propriétaire et du compte courant. Aucun changement de mot de passe, invitation, création de compte ou promotion privilégiée.
- Création et renommage des disciplines en QA. Nouveau livre brouillon affecté à un professeur. Ajout des chapitres, séances et fichiers par le circuit équipe L2.3. Les livres publiés gérés par ce circuit acceptent des propositions de titre, résumé, ordre et accès aux ressources autorisées. Échange de positions dans un même parent par glisser-déposer ou flèches. Une proposition en attente par livre.
- Vérification de version et décision du professeur affecté distinct de l’auteur. Validation avec application immédiate en QA ou retour motivé. Les identifiants des leçons et séances sont conservés. Les disciplines et la gestion des comptes restent des opérations administratives directes.
- Inscription au cours distincte des classes L2.4 et des autorisations individuelles Premium de 1, 7 ou 30 jours. Révocation possible, y compris automatiquement lors de la suspension élève ou d’un changement de tarif de la ressource. L’accès gratuit public demeure indépendant de l’inscription. Pas de paiement ou de protection supplémentaire du média chez un hébergeur externe.
- Historique des 100 dernières opérations administratives et étapes du circuit équipe. Pas de restauration automatique.

## Vérifications

PASS en QA sur transaction annulée (qa/l28_check.sql). Refus anonyme, assistant, élève, parent et professeur sur le tableau. Protection contre l’auto-modification et la promotion admin. Rôles, assistant, inscriptions, discipline, brouillon, proposition et approbation par le professeur, échanges de séances et chapitres, renommage, ressource Premium masquée, autorisation et révocation, journal. Aucune demande ou entrée de test restante et 59 quiz disponibles après contrôle.

PASS TypeScript ciblé et Chromium local avec réponses simulées pour les interactions du tableau, l’échange de séances, le compte protégé, l’inscription et les largeurs 320/390/768/1440. Recette authentifiée de bout en bout avec le propriétaire QA et vérification sur appareils physiques à compléter. Le compte propriétaire a été identifié par ses rôles, sans inspection des identifiants de connexion.

## Suite

Revue renforcée des permissions transverses avant pilote et L3 abonnements, ressources Premium et Stripe en mode test. Le lecteur public V3 reste filtré sur les ressources gratuites. La découverte et la lecture intégrales du catalogue payant seront traitées avec L3. Aucun déploiement en production.



## L2.10.3 — Présentation publique, Tafsir (21 décembre 2026)
- QA : import transactionnel de 135 épisodes de Tafsir du Coran (El Hadj Dalo Sylla Karamba Diaby), 5 chapitres par plages, 135 leçons/séances/ressources, 202 vidéos gratuites visibles du rôle anonyme. Ordre source préservé. Lecture effective des 135 liens à vérifier individuellement.
- Interface : retrait des mentions internes, 4 cartes vidéo sur la landing, retrait du doublon fictif Tafsir, nom PWA public, accueil racine et indexation activés seulement dans le build production autorisé.
- Script additif `ops/release/tafsir_import.sql` avec cible explicite : QA vérifiée ; exécution production après migration V3 seulement. Refus des collisions, pas de suppression. Source CSV conservée.
- Production non modifiée : correctifs/rollback validés localement sur le Mac (Claude Code) non présents dans GitHub ; les réconcilier avec la branche des cours directs et disciplines, effectuer une nouvelle sauvegarde restaurée puis recette de la version complète. Pas de suppression de base ni de bascule avant ces contrôles.
- Configuration à la bascule : identifiants des livres issus du véritable import (dont VITE_KARANTA_TAFSIR_ID), APP_URL et Auth redirect, domaine officiel, SMTP, contrôle des droits et préservation de l'ancienne interface.


## L2.10.4 — Consolidation du candidat public
- Commit Claude Code 5ec34ff697f43b2c65ea3813e94204ba53b4fbd4 reçu. Fusion manuelle avec la branche des cours simples et du Tafsir, sans toucher main.
- Extensions de migration production : discipline staff, séries de directs, notifications récurrentes et Tafsir. Les variantes production utilisent les fonctions et tables privées kv3, avec garde d'organisation et empreintes des fonctions attendues. La file d'e-mails récurrente remplace le correctif simple de report (statut rescheduled conservé).
- Rejeu natif obligatoire sur sauvegarde fraîche ; contrôle étendu à 202 vidéos, création de discipline et classe, planification/report/annulation de trois directs et vérification de l'absence de lien public. Les tests de droits sur la copie doivent être rejoués. Aucun résultat de cette nouvelle recette n'est revendiqué avant son exécution.
- La mise en service exigera également le déploiement de la fonction send-live-notifications actualisée, APP_URL, paramètres Auth, identifiants front relus après migration, et essai réel d'e-mail. Ne pas supprimer QA ni les anciennes bases.

## L2.10.5 — Recette locale du candidat public (21 décembre 2026)
- Séquence complète rejouée sur la sauvegarde du 21/12/2026 à 00 h 07 UTC : données historiques conservées, 202 vidéos gratuites, 10 suites de droits PASS, retour puis reprise PASS. Rejeu sur une sauvegarde fraîche : **à faire**.
- Défauts bloquants corrigés : création de classe impossible (portée des cours), avis « cours mis à jour » répété chaque semaine, second report ou seconde annulation d'une série non annoncés, e-mails vers une page absente après le retour.
- Ordre de bascule : définir APP_URL et déployer send-live-notifications avant la migration. Sinon, les e-mails des directs contiennent un lien incomplet.
- Erreur TypeScript de ShareLive.tsx corrigée : upcomingSeries conserve le type des séances.
- Message de partage des directs : texte de test en QA seulement ; en production, partage manuel par défaut. L'annonce d'un e-mail automatique exige VITE_KARANTA_LIVE_EMAILS=enabled. À définir dans Vercel (Production), puis redéployer, seulement après réception d'un e-mail réel envoyé par la tâche planifiée. À retirer, puis redéployer, si les envois sont coupés : le site ne détecte pas une panne.
- Verdict : NO GO tant que la recette n'a pas été rejouée sur une sauvegarde fraîche. Non testés : SMTP et Brevo réels, tâches planifiées, téléphone physique.

## 2026-12-21 — Déploiement Karanta V3 (L2.10.2)

- Sauvegarde fraîche et recette finale validées par Claude Code selon confirmation du propriétaire. Autorisation de bascule reçue.
- Fonction de notifications déployée avant la migration. Migration transactionnelle appliquée au projet Supabase de production ; contrôles post-migration réussis, catalogue de 202 vidéos gratuites, données existantes conservées.
- Branche main avancée sans réécriture vers le candidat testé e5d7ad9dacbb7e3b7787a4c3fa23b38446847612. Déploiement Vercel Production READY, alias karanta.diakspora.com attribué. Identifiants de contenus issus de la migration configurés pour le build.
- **Accès public en attente :** le DNS externe du sous-domaine pointe encore vers l'ancien hébergement. Corriger uniquement cet enregistrement, puis vérifier HTTPS, accueil, catalogue et parcours de connexion sur le domaine officiel. Aucun projet ni contenu supprimé.
- Partage manuel des invitations maintenu jusqu'à la preuve d'un envoi réel. SMTP/Brevo et téléphones physiques restent à tester avant élargissement de la bêta.
- Verdict : migration et déploiement réussis ; ouverture publique non validée tant que le DNS n'est pas corrigé et le domaine vérifié.

## 2026-12-22 — Rattachement DNS

- Zone N0C du seul sous-domaine karanta.diakspora.com : remplacement de l'ancienne adresse A par les deux IPv4 recommandées par Vercel, 216.150.1.1 et 216.150.16.1, TTL 300. Ancienne valeur 146.88.232.18 (TTL 14400), conservée comme référence de retour DNS.
- CNAME non utilisé pour préserver les MX, TXT et NS coexistants. Aucun autre enregistrement ni hébergement modifié.
- Vercel confirme les deux adresses, domaine vérifié, aucun conflit et misconfigured=false. Alias associé au déploiement V3 de production.
- Premier accès HTTPS depuis le navigateur : erreur protocole HTTP/2. Vérification réelle de l'accueil et du catalogue encore à effectuer avant diffusion du lien aux testeurs.

## 2026-12-22 — HTTPS et ouverture de la bêta

- Diagnostic : aucun certificat TLS Karanta dans l'inventaire Vercel. Certificat émis pour karanta.diakspora.com avec renouvellement automatique. DNS confirmé valide et déploiement READY.
- Vérification réelle anonyme via navigateur sur le domaine officiel : accueil /presentation, catalogue /v3/apprendre (4 formations, 202 séances vidéo gratuites), livre Nahou, première séance et écran de connexion accessibles en HTTPS.
- Verdict : ouverture aux premiers testeurs autorisée ; authentification réelle, SMTP/Brevo et téléphones physiques restent à contrôler. La landing contient une mention « Trois formations » à harmoniser avec les quatre cartes affichées.

## 2026-12-22 — Consolidation Supabase Free

- Sauvegarde QA locale confirmée par le propriétaire ; projet QA mis en pause et vérifié.
- Ancien projet karanta-nouveau réactivé temporairement pour inventaire ; contenus pédagogiques et fichiers audio présents. Remis en pause, aucune suppression avant archivage distinct.
- Sabougnouma réactivé et ACTIVE_HEALTHY ; test SQL SELECT 1 réussi. Les deux projets historiques sont INACTIVE.
- Projet Karanta production inchangé et actif ; aucun changement de configuration ou de code de production.
