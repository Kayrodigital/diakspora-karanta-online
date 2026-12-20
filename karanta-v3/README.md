# Karanta V3 · L2
Aperçu autonome dans public/v3/index.html. Ouvrir directement ou servir le dossier public via un serveur statique. Le chemin /v3/index.html est indépendant des routes TanStack. Ne pas rediriger la racine vers cet aperçu.
Depuis la racine du dépôt, exécuter npm ci --prefix karanta-v3 puis node karanta-v3/build.mjs et node karanta-v3/verify.mjs sous Linux. Les tests utilisent Chromium et écrivent des captures dans le répertoire courant.
Les classes, la librairie et le Majliss restent illustratifs. Exercices, signets, brouillons et progression utilisent exclusivement le navigateur, sous le préfixe karanta:demo:v3:. Ne saisir aucune information sensible. Le catalogue utilise uniquement la lecture publique Supabase QA. Aucun paiement.
Le modèle de démonstration suit Discipline → Livre ou méthode → Chapitre → Leçon → Séance → Ressources. Les exercices permettent de terminer une séance, sans validation par un professeur. La progression connectée reste hors de cet aperçu. Ne pas importer les progrès fictifs.
Images Higgsfield du lot L0.2. Les deux exemples audio sont synthétisés avec eSpeak NG en arabe. Remplacer par des enregistrements validés avant publication pédagogique. Polices et bibliothèques sous leurs licences respectives dans public/v3/media/licenses.txt.

## Catalogue et parcours

Ouvrir /v3/index.html#apprendre. Tous affiche les essais, les annonces pédagogiques et les livres publiés dans la section Parcours de recette. En solo affiche les essais autonomes. En classe affiche seulement les orientations publiques. Aucun lien vers un groupe privé.

Le navigateur lit la hiérarchie publiée de l’organisation QA sur wtwrxxuqdvtfkkeimird avec la clé publiable. Les requêtes excluent les séances payantes, les ressources non autorisées, les chemins de stockage, les données personnelles et les URL de médias. Aucun identifiant de compte, jeton d’administration ou accès à la production. Le bouton Actualiser renouvelle la lecture en mémoire.

Le jeu de recette au 20 décembre 2026 contient un seul livre publié visible en visiteur. La séance est une présentation, sans support public visible. Ne pas publier les brouillons pour alimenter la démo. Les profils de Mon espace sont fictifs et ne sont pas un mécanisme d’authentification. Aucun transfert des notes ou repères vers la base.

Depuis la racine, REQUIRE_QA=1 node karanta-v3/catalogue.test.mjs vérifie le parcours Livre QA fictif, les filtres, les profils et le mode déconnecté. Cette suite simule volontairement une panne réseau en fin de parcours. Si le jeu QA est renouvelé, adapter les titres des assertions. Ne pas exécuter contre la production.
