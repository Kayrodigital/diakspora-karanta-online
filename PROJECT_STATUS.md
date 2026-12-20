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
