# Karanta V3 · Lot L2.7 · 20 décembre 2026

**Décision** — Centre de notifications et rappels en QA, branche feat/karanta-v3-l27 à partir du L2.6. Production inchangée. [Bilan L2.6](https://github.com/Kayrodigital/diakspora-karanta-online/blob/feat/karanta-v3-l26/PROJECT_STATUS.md) · [Roadmap](ROADMAP.md).

## Fonctionnalités

- Cloche et compteur de non-lus dans la navigation V3 pour les comptes QA éligibles (élève, parent, professeur). Centre en dialogue responsive, filtre Toutes/Non lues, lecture/non-lu, tout marquer lu, navigation interne vers révisions, planning ou bilan. Sur mobile catalogue/séance, l'en-tête compact est conservé : accès via Mon espace.
- Rappel de révisions personnalisées calculé à partir des échéances L2.6 encore accessibles, groupé par profil. Rappels des classes actives à 15 min, 1 h (défaut) ou 24 h, annulations récentes et nouvelle clé sur report.
- Devoir audio à corriger pour l'enseignant attribué ; correction disponible pour l'élève et son parent autorisé. Alertes parentales de retard/absence non excusée (7 jours) et validation d'une séance (30 jours). Aucun chemin de stockage, lien de réunion, donnée d'autres familles ou élève non attribué dans les notifications.
- Préférences et état lu personnels par compte et organisation. Les événements sont recalculés à l'ouverture, au focus et toutes les 60 secondes si visible, sans créer de copies permanentes des données pédagogiques. Corrections et validations récentes : 30 jours ; devoirs en attente : 30 jours ; annulations : 7 jours. Les événements retirés ou devenus inaccessibles disparaissent.
- PWA : contrat de payload version 1 générique, sans nom, devoir, lien ni donnée de mineur ; clic vers l'espace Karanta même origine. Aucun abonnement push, permission navigateur, fournisseur externe, e-mail, SMS, cron d'envoi ni cache de données privées.

## Recette ciblée

- PASS — migration QA qa/l27_notifications.sql. RPC public SECURITY INVOKER, logique autorisée privée, RLS sans politiques directes et tables privées sans droits pour les clients.
- PASS — qa/l27_check.sql (rollback) : vrai élève, parent, professeur, assistant non habilité, foyer distinct, anonymat ; fenêtres 1h/24h, report/annulation, corrections audio existantes et devoirs, validation canonique, absences, lecture idempotente et indépendante, préférences par compte, Premium et retrait classe/relation. Aucun lien de salle ni chemin audio dans le flux. Aucune fixture de recette persistée.
- PASS — qa/l26_check.sql de non-régression et qa/l25_cache_check.cjs. qa/l27_push_check.cjs : payload générique uniquement, rejet des données supplémentaires, navigation même origine. Advisor : INFO RLS sans politiques directes volontaire pour tables non exposées ([détail](https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy)).
- PASS — TypeScript ciblé. Chromium local sur composant réel avec RPC simulés : compteurs, filtres, lecture/non-lu, tout lire, préférences, erreur/reprise, déconnexion, 320/390/768/1024/1440 sans débordement. Autorisation et données réelles testées par SQL ; parcours authentifiés complets sur la preview et appareils physiques restent à recetter.

## Limites / prochaine étape

Rappels en application ouverte uniquement, pas de livraison en arrière-plan. Avant tout push : consentement par appareil, révocation, gestion des comptes/mineurs, VAPID côté serveur, tâches planifiées idempotentes, logs sans données sensibles et recette iOS/Android. Définir rétention des marqueurs de lecture et limites de charge avant production. Déclencheurs des assistants/administrateurs (flux de publication, etc.) non inclus dans L2.7. Pas de modification des fonctionnalités L2.6 ni des droits et données production.

Prochain lot proposé : L2.8 — administration, rôles, gestion des contenus et workflows.
