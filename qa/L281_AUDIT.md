# Karanta V3 · Audit transversal L2.8.1 · 20 décembre 2026

**Décision proposée : suspendre l’ouverture des ventes.** Préparer Stripe en environnement de test reste possible. L’achat, l’accès effectif au contenu et la révocation doivent être démontrés ensemble avant le premier paiement réel.

Périmètre QA du commit 2aea9474fcb73849773a6f52543fcb0eef267d9e. Aucun changement de production. [Prévisualisation L2.8](https://diakspora-karanta-online-fs8bkrivm-kayro-digital.vercel.app/v3/connexion). La branche main est identique à la référence 0e210052 lors du contrôle. Audit ciblé sur les parcours L2.1 à L2.8, sans certification de sécurité ou de conformité réglementaire.

## Priorités de correction

| Priorité | Constat et preuve | Critère de recette |
|---|---|---|
| Bloquant pour la vente | Le catalogue emploie le client public, filtre les ressources et séances gratuites et force le type gratuit dans src/features/v3/platform/catalogue.ts, lignes 39, 59 et 63. Le contrôle SQL Premium est positif mais aucune ressource Premium active ni autorisation durable en QA au relevé. | Un même cours test reste découvrable sans livrer de média privé, devient lisible après attribution et inaccessible après révocation ou expiration. Tester également une séance dont l’unique ressource est Premium. |
| Bloquant pour la vente | Les 59 ressources vidéo gratuites autorisées sont des références YouTube. Le changement de droits Karanta régit la visibilité des références en base. La protection de la diffusion externe n’est pas démontrée. | Choisir le mode de diffusion payant et tester son contrôle réel, y compris après expiration, avant toute commercialisation. |
| Bloquant pour la recette admin | Profil et rôle admin actifs. Confirmation de l’adresse encore absente au relevé. Le message générique de Access.tsx ne distingue pas ce cas. Le lien dans Other.tsx mentionne uniquement professeur et assistant. | Confirmation par le titulaire, connexion réelle depuis /v3/connexion, redirection /v3/equipe, ouverture des cinq onglets, actualisation, déconnexion et vérification du retour en accès privé. Ajouter une indication de confirmation et une option de renvoi contrôlée. |
| Avant pilote | Les salles directes sont refusées aux mineurs et âges inconnus. Le lien de replay dans Classes.tsx suit une branche distincte. Aucun replay prêt en QA. | Valider une politique dédiée aux replays et tester un exemple autorisé avec mineur, parent, autre foyer, retrait et compte suspendu. |
| Avant pilote | L’espace générique /v3/espace affiche aussi les profils fictifs et des notes locales. La gestion des utilisateurs couvre les comptes existants. | Séparer la démonstration de la navigation familiale réelle, rendre le retour au tableau explicite, recetter invitation et récupération d’accès. |

## Contrôles effectués

Les tests SQL utilisent des rôles et identités simulés dans des transactions annulées. Ils vérifient les décisions du serveur, sans démontrer la connexion par mot de passe ni l’expérience authentifiée de bout en bout.

| Test | Résultat et portée |
|---|---|
| L2.1–2.3 | 57 numéros distincts Al-Akhdari de 1 à 57 et 59 quiz disponibles. Reprise, question et validation couvertes par les tests de classe. Publication refusée à l’assistant. Pas de relecture doctrinale ni de test complet des vidéos. |
| [L2.4.2 accès](l242_access_check.sql) | Réussi. Gratuit, Premium sans droit, accordé, révoqué, publication assistant. |
| [L2.4.2 classes](l242_check.sql) | Réussi. Affectations, deux foyers, créneaux, restrictions d’âge, validation interclasse. |
| [L2.5](l25_check.sql) | Réussi. Majliss, retrait, favoris, reprise et isolation. |
| [L2.6](l26_check.sql) | Réussi. Quiz, non-duplication, correction, échéances et progression distincte de la validation. |
| [L2.7](l27_check.sql) | Réussi. Visibilité des notifications, préférences, lecture indépendante, retrait de droits. |
| [L2.8](l28_check.sql) | Réussi en substituant à la sélection du propriétaire le compte admin QA demandé. Quatre livres et huit comptes retournés au tableau. Refus des autres profils, auto-modification, promotion privilégiée et auto-approbation testés. |
| [Extension L2.8.1](l281_check.sql) | Réussie avec le même administrateur. Refus motivé, retrait sans changement du catalogue et absence de restauration automatique d’un droit Premium après suspension puis réactivation. Le fichier réutilisable sélectionne l’unique admin actif sans publier son identité. |
| [Cache](l25_cache_check.cjs) et [push](l27_push_check.cjs) | Réussis. Cache public limité et notification générique simulée. Aucun envoi réel en arrière-plan. |
| Vercel | Réponses HTTP 200 via accès Vercel autorisé pour connexion, équipe, espace et boutique. Le contrôle HTTP ne valide pas les écrans après connexion. |

## Comparaison Figma ciblée

Trois écrans mobiles relus dans Figma et confrontés aux composants du commit. Pas de nouvelle vérification pixel par pixel des 148 vues.

- [Professeur](https://www.figma.com/design/D3SfA1WcJCMAeVcnilEwAE/Karanta?node-id=66-1514) — la relecture existe. Le raccourci vers le bureau arabe et la synthèse devoirs / prochain cours visibles dans la maquette ne sont pas repris sur le tableau de cette branche. Vérifier les travaux bilingues parallèles avant toute réintégration.
- [Famille](https://www.figma.com/design/D3SfA1WcJCMAeVcnilEwAE/Karanta?node-id=66-431) — choix du profil et bilan présents. Prochain cours, devoirs de la semaine et dernier retour sont répartis entre planning et notifications.
- [Librairie](https://www.figma.com/design/D3SfA1WcJCMAeVcnilEwAE/Karanta?node-id=66-3162) — la route boutique utilise encore la page d’attente Other. Catalogue marchand et panier relèvent du L3.1.

## Décision de sortie

L2.8.2 proposé pour fermer la recette admin, préparer un média Premium de test sans vente, vérifier les replays et séparer les démonstrations. Une revue renforcée des permissions et des paiements reste recommandée avant activation réelle. Les tests de laboratoire ne constituent pas une validation des mineurs sur appareils physiques.
