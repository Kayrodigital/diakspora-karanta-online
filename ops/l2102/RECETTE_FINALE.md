# L2.10.2 · Recette finale locale · 21 décembre 2026

**Verdict : la branche intégrée passe la recette locale (OUI, en local).** Les trois correctifs sont dans les fichiers de la branche `feat/karanta-v3-l2102`, sans commit ni push. La mise en service reste une décision séparée, soumise aux contrôles sur le vrai service listés ci-dessous.

## Contrôles à faire sur le vrai service
| Contrôle | Quand | Critère |
|---|---|---|
| Sauvegarde fraîche, restaurée et migrée en local | Juste avant | `restore_native.sh` va au bout, totaux relevés |
| Direct à venir avec lien public | Juste après la migration | Voir « Liens publics déjà en base » |
| `APP_URL` des Edge Functions | Avant toute tâche planifiée | Vaut `https://karanta.diakspora.com`. Absente, les boutons des e-mails, les invitations et le retour de paiement mènent à l'ancienne adresse Vercel |
| Adresses de redirection Auth | Avant la première invitation | `https://karanta.diakspora.com/v3/connexion` autorisée |
| SMTP de Supabase Auth | Avant la première invitation | Confirmation et récupération reçues sur une adresse de test, hors indésirables ; les modèles locaux sont en anglais, vérifier ceux de production |
| Brevo | Avant de laisser la tâche d'e-mails active | Un direct de test planifié, reporté puis annulé : trois e-mails reçus sur des adresses de test |
| Tâches pg_cron et secrets Vault | Après la migration | Les 2 tâches et les 2 secrets sont toujours présents |
| Téléphone physique, iPhone et Android | Après la publication | Connexion, une vidéo, une note, installation sur l'écran d'accueil (nom « Karanta ») |
| Liens Nahou, Tajwid, Al-Akhdari, « Essayer un vrai cours » | Après la publication | Aucun ne renvoie au catalogue |

Environnement : Supabase natif sans Docker (PostgreSQL 17.12), deux copies de la sauvegarde réelle sur 127.0.0.1. Comptes fictifs `@recette.test`, e-mails dans Mailpit. Serveurs web sans accès au réseau externe, navigateur bloqué vers Supabase, Vercel, Brevo et Stripe. Seuls YouTube et les polices étaient joignables. Aucun secret d'envoi présent, file d'appels sortants vide.

V3 testée : la branche intégrée (`e47c7c3` et modifications locales non commitées). Son garde d'environnement a été remplacé dans une copie temporaire, afin de viser la pile locale. Le garde du dépôt, inchangé, est testé à part.

## Correctifs intégrés
| Correctif | Où | Preuve sur la copie neuve |
|---|---|---|
| Textes de classe | `correctif_textes_classe.sql`, dans `migration_sequence.sh` | Ressources sans palier visibles, avant et après : élève 9 et 9, professeur 12 et 12, visiteur 0 et 0. Aucune perte de lecture, tous acteurs et toutes tables |
| E-mails de report | `correctif_report_email.sql`, dans `migration_sequence.sh` | Fonction d'envoi réelle, appel Brevo détourné vers Mailpit : 4 avis de création, 4 de report, 4 rappels au nouvel horaire, 4 annulations, aucun doublon, aucun lien de salle |
| Interface | Fichiers `src/` et `public/` | 22 pages publiques sans « QA », « Recette » ni « maquette » |

`correctif_interface.patch` est conservé comme trace : **il est déjà appliqué, ne pas le rejouer.** L'intégration le complète sur ce qu'il oubliait :
- titre d'onglet « Connexion QA », FAQ « recette du pilote adulte », nom de l'application installée « Karanta QA » ;
- « Les exercices ouvriront plus tard » : la rubrique Révision et ses rappels sont masqués tant qu'aucun exercice n'est publié ;
- dans l'éditeur de l'équipe, le libellé « en QA » dépendait d'une variable homonyme.

Restent affichés, car exacts : les quiz historiques (accueil, fiche Al-Akhdari, « Lire l'arabe ») et la question de la séance de découverte.

## Séquence de migration
`bash ops/l2102/migration_sequence.sh annuler|valider` écrit une transaction unique : étude, invitations, avis, services, deux correctifs, import, publication, affectation. Le script ne se connecte à rien. `restore_native.sh` l'utilise pour la répétition annulée. `restore_check.sh` (Docker) reçoit les mêmes correctifs mais n'a pas été exécuté. `rehearse_all.py` (projet QA distant) reste inchangé, sans les correctifs.

`identifiants_front.sql` donne ensuite les quatre variables `VITE_KARANTA_*`. Lors de ce rejeu, Nahou et Tajwid ont reçu de nouveaux identifiants, et l'accueil V3 comme la présentation ouvrent les bonnes fiches.

## Totaux
| | Avant | Après |
|---|---|---|
| Comptes, notes, progressions | 3, 1, 1 | 3, 1, 1 |
| Quiz publiés / brouillons | 3 / 57 | 3 / 57 |
| Questions, tentatives, réponses | 297, 1, 2 | 297, 1, 2 |
| Livres publiés | 2 | 4 |
| Séances publiées | 62 | 72 |
| Vidéos gratuites | 57 | 67 |
| Politiques RLS | 270 | 297 |
| Tables privées V3 | 0 | 23 |

## Résultats
| Scénario | Résultat | Preuve ou suite |
|---|---|---|
| Migration interrompue | PASS | 4 pannes et 1 coupure, base inchangée |
| Ancien site sur base historique | PASS | Référence |
| Ancien site sur base migrée, sans SQL de retour | ÉCHEC attendu | Les 9 textes sont désormais présents ; liens de direct et de replay toujours refusés : jouer le SQL de retour |
| Ancien site après `retour_interface.sql` | PASS | Mêmes lectures, écritures V3 conservées |
| Reprise de la V3 après retour | PASS | Liens redevenus privés, aucun avis envoyé |
| 67 vidéos, ordre, titres, visiteur anonyme | PASS | 57 + 5 + 5 ; 67 disponibles sur YouTube ; lecture réelle d'une vidéo par livre |
| Nahou et Tajwid : reprise, progression, notes | PASS | Relus après rechargement |
| Liens de la page de présentation | PASS | Identifiants importés |
| Liens de l'accueil V3 | PASS | Identifiants générés à l'import, aucun identifiant de QA |
| Connexion, invitation, confirmation, récupération | PASS | Mailpit ; lien rejoué refusé ; compte sans invitation refusé |
| Envoi SMTP réel | NON TESTÉ | Exige la configuration réelle |
| Suites de droits (10) | PASS | Sur la copie neuve migrée par la séquence intégrée |
| E-mails de direct : création, report, rappel, annulation | PASS | Mailpit ; bouton vers `APP_URL` |
| Familles, organisations, mineurs | PASS | Lien direct refusé à un mineur |
| Professeur sans pouvoir sur Nahou et Tajwid | PASS | 18 refus, avec la portée réelle, sans la fixture Tajwid des suites |
| Comptes Auth réels | PASS | Empreinte identique, aucune connexion |
| Brouillons invisibles, aucun quiz publié | PASS | |
| 2 quiz historiques accessibles, corrigés | PASS | Par les pages historiques, conservées dans la V3 |
| Quiz « L'intention » | PASS | Cours resté archivé, quiz non proposé à l'élève, comme avant |
| Validation par le professeur | PASS | Auto-validation et double validation refusées |
| Ordinateur et mobile (390 px) | PASS | Aucun débordement ; appareil physique NON TESTÉ |
| Gardes d'environnement | PASS | 10 cas, dont mauvaise base et clé secrète |
| Majliss, catalogue | PASS | 1 village, 1 professeur, 0 audio |
| Majliss, écoute | NON TESTÉ | Aucun enregistrement |
| Notifications internes | PASS | Refus anonyme et hors organisation |
| Push et e-mails Brevo | NON TESTÉ | Envois externes désactivés |
| Storage : supports et devoirs oraux | PASS | Refus élève, autre famille et Nahou |
| `admin-members` | PASS | Invitation reçue dans Mailpit |
| Paiement, assistant de cours IA, webhook Stripe | NON TESTÉ | Secrets absents ; paiement : « en cours de configuration » |
| Tâches planifiées | NON TESTÉ | Volontairement absentes |
| Suites l25 et l27 | NON TESTÉ | Fixtures audio absentes de la production |

## Liens publics déjà en base
La base sauvegardée contient un direct passé (13 septembre 2026) avec un lien public, lisible par toute la classe, mineurs compris. La migration n'y touche pas. Si la sauvegarde fraîche contient un direct **à venir** avec un lien public, jouer `reprise_interface.sql` après la migration : il rend ces liens privés sans envoyer d'avis (testé, 0 lien public restant).

## À savoir avant la bascule
- **Les identifiants Nahou et Tajwid changent à chaque import.** Ordre obligatoire : sauvegarde fraîche, migration et correctifs, lecture des identifiants, variables `VITE_KARANTA_*`, construction, puis promotion.
- La racine du site garde l'ancien accueil. La V3 est sous `/presentation` et `/v3`. `/presentation` demande aux moteurs de ne pas l'indexer.
- Les pages historiques gardent leur propre connexion : un élève de la V3 s'y reconnecte pour ouvrir les quiz et « Lire l'arabe ».
- **Défaut déjà présent dans la base historique** : créer un direct ou changer son statut y échoue (`audience_group is ambiguous`). La migration corrige cette fonction.
- Une question posée sur Nahou ou Tajwid est refusée (« Professeur non affecté »), conformément à la portée retenue.
- Planifier un direct V3 prépare des e-mails pour les élèves et les parents si la tâche planifiée est active. Leur bouton mène à `APP_URL` : vérifier cette valeur, car à défaut il pointe vers l'ancienne adresse Vercel.
- À masquer ou annoncer comme fermés pendant la bêta : exercices V3, écoute Majliss, Boutique V3, paiement, assistant de cours IA.

Preuves détaillées, privées, hors dépôt : `~/Karanta-recette-finale/preuves`, fichiers `int-*` pour la branche intégrée.
