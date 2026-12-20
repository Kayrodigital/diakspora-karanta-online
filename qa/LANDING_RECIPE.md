# Landing publique Karanta — préparation V3
Route distincte /presentation (preview uniquement) ; l'accueil applicatif /v3 reste inchangé.
Le récit suit trois tableaux : transmission traditionnelle, continuité à distance, pratique personnelle. Le catalogue est celui de la QA vérifié en lecture seule : 5 Nahou, 5 Tajwid, 57 Al-Akhdari. Les liens individuels ciblent les identifiants de livres QA : les résoudre à nouveau lors du portage production. Vidéo authentique de Nahou Al-Wadih leçon 1 (xmiV_m-s3YI), iframe youtube-nocookie chargée sur clic et lien de secours ; aucune lecture automatique au chargement. Le contrôle automatisé simule le réseau YouTube, pas le décodage vidéo réel.
L'inscription demeure sur invitation, l'URL de connexion active le mode invitation existant. Aucun formulaire de collecte, aucun changement de permissions ni consultation des données de profils.

## Direction film d'ouverture (phase suivante)
Visuels I01/I02/I07/I10 existants : illustrations semi-réalistes, pas de photographie documentaire. La version actuelle anime les images au scroll, sans film publicitaire généré.
Pour produire un film court Higgsfield : valider les images de référence et le coût avant toute génération. Format 16:9 bureau, variante portrait 9:16 mobile, 10–12 secondes, sans son ni texte incrusté.
- Plan 1 (I01) : travelling avant lent, très léger déplacement des feuilles en premier plan, enseignant et élève concentrés sur la tablette ; fin en plan rapproché. Lumière douce dorée, espace négatif gauche.
- Plan 2 (I07) : raccord sur le geste d'ouverture d'un livre puis lent travelling latéral vers une élève regardant un cours sur son ordinateur. Garder les mains et visages naturels, aucune réinterprétation du texte religieux ni imitation de l'Imam Ba.
- Plan 3 (I10) : plan rapproché de l'élève qui lit, mouvement caméra minimal, lumière naturelle, fin immobile pour raccord avec plan 1.
Exporter boucle mute, H.264 + WebM, affiche I01/I02, objectif poids < 3 Mo bureau et < 1,5 Mo mobile. Charger seulement si connexion et préférences mouvement le permettent. Pas de vidéo sans accord de coût et validation visuelle.

## Recette
- Test local composant React/esbuild, Chromium : 320, 360, 375, 390, 768, 1024, 1440 ; menu mobile, récit scroll, changement de parcours, FAQ, ouverture/fermeture de vidéo simulée, préférence reduced-motion, pause et destinations.
- Contrôler Vercel Preview et les liens réels. Avant production, préparer les métadonnées et le domaine canonique, résoudre les livres dans la base de production, valider la vidéo sur appareils réels, la conversion invitation/connexion et les mentions légales/confidentialité. Ne pas promouvoir le backend QA.

## Film réalisé — L2.10.1
Deux générations Higgsfield Seedance 2.6, 84 crédits chacune (168 maximum autorisés). Films semi-réalistes 12,04 s, originaux 1280×720 et 720×1280, sans audio. H.264 web faststart : 1280×720 (1 109 219 octets) et 540×960 (754 425 octets). Visuels contrôlés par plan. La séquence inclut enseignant/élève, livres/tablette, cours à distance et élève lisant. Pas de personnage présenté comme l'Imam Ba.
Intégration React : vidéo responsive, sans son, en boucle, contrôle pause, affiche statique si échec ou économie de données, connexion 2G/3G, préférence de mouvement réduit ; arrêt hors écran ou onglet masqué.
Tests Chromium locaux : lecture réelle des deux formats, pause/reprise, absence de requête vidéo en mouvement réduit / économie de données / connexion 3G, secours média indisponible, recette existante aux sept largeurs. Validation finale sur Vercel et appareils réels à effectuer avant production. Aucun changement de production.
