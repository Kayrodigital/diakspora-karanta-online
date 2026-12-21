# L2.10.2 · Retour à l'ancienne interface

Procédure testée en local le 21 décembre 2026, puis rejouée le même jour avec la branche intégrée. Rien n'a été exécuté sur Vercel ni sur Supabase distant.

**Principe : on revient au site précédent en gardant la base V3 et toutes les écritures.** Restaurer la sauvegarde effacerait les écritures postérieures à la bascule. C'est un dernier recours en cas de données abîmées, pas un retour ordinaire.

Version historique testée : `main` au commit `0e2100526b08f21e3750cc167b4e7ad5e5979f9f`, déploiement `dpl_9SPVoL9o9sGorc9htb51TtJgu4R5`, celui qui sert karanta.diakspora.com au 21/12/2026. À relire avant la bascule, car un nouveau déploiement le remplacerait.

## Cas 1 · La migration échoue
La transaction s'annule seule. Vérifier les totaux, laisser le site en place, ne rien restaurer.
Testé par des pannes à 25, 50, 75 et 100 % du script et par une coupure avant validation : schéma et données identiques à chaque fois.

## Cas 2 · Le nouveau site pose problème, la base est migrée
1. **SQL d'abord** : jouer `retour_interface.sql` sous le rôle `postgres`, avec arrêt à la première erreur.
   `psql -X -v ON_ERROR_STOP=1 -f ops/l2102/retour_interface.sql`
2. **Vercel ensuite** : projet Karanta, Deployments, ouvrir `dpl_9SPVoL9o9sGorc9htb51TtJgu4R5`, puis Instant Rollback. Ne pas modifier les variables : l'ancien déploiement contient déjà les siennes. Après un retour, Vercel cesse d'affecter automatiquement le domaine aux nouveaux déploiements : il faudra promouvoir explicitement le suivant.
3. Contrôler les critères ci-dessous.

Entre les étapes 1 et 2, la V3 reste utilisable. Seule la protection des liens de direct est suspendue.

### Ce que fait le SQL
- Suspend les déclencheurs `kv3_242_no_public_room` et `kv3_282_guard` de `public.live_sessions`. Ils refusent les liens de direct et de replay saisis dans l'ancienne interface.
- Garde lisibles les ressources de classe sans palier d'accès, comme dans la base historique.
- Ne modifie et ne supprime aucune donnée. Peut être rejoué.

### Critères de réussite
- Connexion d'un élève, d'un professeur et d'un administrateur.
- Catalogue visible, une vidéo lisible.
- « Lire l'arabe », leçon 1 : 2 documents affichés à l'élève de la classe.
- Une note écrite dans la V3 est relue ; une progression « Terminé » est conservée.
- Quiz « Lettres solaires et lunaires » et « L'eau pure » corrigés.
- L'administrateur ajoute un replay sans erreur.
- Comptes, notes, progressions et tentatives : aucun total inférieur à celui relevé avant le retour.

### Limites connues après le retour
- Les liens des directs planifiés dans la V3 ne sont pas recopiés : voir « Liens de direct ».
- Restent en base mais ne s'affichent pas : reprise vidéo, devoirs oraux V3, avis bêta, notifications internes, favoris Majliss.
- Nahou et Tajwid restent publiés. L'ancienne interface numérote mal leur première séance (« Cours 04 sur 5 »), car elle ignore l'ordre des chapitres. L'ordre en base est correct.
- **Plus de 50 directs :** l'ancien espace professeur n'en charge que 50, en commençant par les plus lointains. Avec de longues séries, les prochains directs peuvent manquer dans sa liste. Aucune donnée n'est perdue.
- Les e-mails des directs V3 renvoient à l'accueil du site, car la page `/v3/classe` n'existe pas dans l'ancien site. `reprise_interface.sql` rétablit le lien.
- Supprimer la classe active ou une matière liée à un livre V3 est refusé par la base. L'archivage reste possible.

## Liens de direct après le retour
**Tant que personne ne ressaisit de lien, les mineurs restent protégés** : les liens V3 restent dans une table privée, invisibles pour tous dans l'ancien site.

**Un lien ressaisi dans l'ancien site n'est plus protégé.** Toute la classe le voit, mineurs et parents compris, et la tâche d'e-mails l'envoie à tous. C'est le fonctionnement historique du site.

1. Avant le retour, lister les directs à venir et noter leurs liens depuis le planning V3 du professeur.
2. Classe avec des mineurs : **ne pas ressaisir le lien.** Le transmettre directement aux adultes et aux parents.
3. Classe composée uniquement d'adultes : Espace professeur, carte du direct, « Gérer », coller le lien, vérifier l'état « Planifié », puis « Enregistrer ». Chaque enregistrement envoie un avis de modification si la tâche d'e-mails est active.
4. **Directs reportés dans la V3** : l'ancien site ne les affiche pas à l'élève tant que le professeur ne les a pas enregistrés ainsi. Classe avec des mineurs : enregistrer avec le champ lien vide.
5. Après la reprise de la V3, remplacer tout lien ressaisi : les mineurs l'ont peut-être reçu. Créer une nouvelle salle.

Liste des directs concernés, sans afficher les liens :
```sql
select s.title, s.starts_at, s.status from public.live_sessions s
join private.kv3_24_lessons l on l.id = s.id
where l.room_url is not null and s.starts_at > now() and s.status in ('scheduled','rescheduled','live') order by s.starts_at;
```

## Revenir ensuite à la V3
1. Jouer `reprise_interface.sql`. Les liens saisis entre-temps deviennent privés, les gardes sont réactivées, aucun avis n'est envoyé à la classe.
2. Promouvoir le déploiement V3 dans Vercel.

Cycle V3, retour, ressaisie de liens, reprise V3 : testé de bout en bout. Notes, progressions, quiz et réponses, questions, positions vidéo, devoirs oraux et avis identiques avant et après la reprise. Aucun lien public restant, accès direct de nouveau refusé aux mineurs.

## Si la base elle-même doit être reconstruite
Cela concerne uniquement une restauration dans un projet neuf. Une migration sur place ne touche ni à pg_cron, ni à Vault.
- **pg_cron** (19 entrées exclues de la copie, 2 tâches) : recréer `karanta-live-email-notifications` (toutes les 5 minutes) et `karanta-expire-shop-orders` (toutes les 10 minutes). Sans elles : aucun e-mail de direct, et le stock réservé par les commandes expirées n'est plus libéré.
- **Vault** (2 secrets) : illisibles hors du projet d'origine. Les recréer avant la tâche d'e-mails, sinon celle-ci échoue.
- **51 écarts de droits** : fonctions d'extensions détenues par `supabase_admin` dans la copie, au lieu de `postgres`. Aucun effet observé sur les suites ni sur les interfaces. Sur Supabase, laisser la plateforme installer les extensions.
- À reconfigurer à part : secrets des Edge Functions, SMTP, adresses de redirection Auth.
