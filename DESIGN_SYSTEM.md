# Design System Karanta V3

[Maquettes et correspondances](qa/L241_ECRANS.md) · [Jetons](src/features/v3/domain/tokens.json) · [Styles](src/features/v3/theme.css)

Réutiliser les jetons existants. Vert profond #0a3026, vert #103f30, menthe #e6efe7, fond #fffdf8, or #f4cd7a et texte #15372c. Titres Fraunces, corps Manrope, arabe Amiri. Cible tactile de 44 px et rayon de 16 px.

Tester les vues mobiles à 360, 375 et 390 px, les tablettes à 768 et 1024 px et le bureau à 1440 px. Contrôler le zoom, le clavier et la lecture RTL des fragments arabes avec voyelles.

## Critères de recette des classes

- Élève, afficher le prochain cours et l’action prioritaire avant l’historique. Rendre la dernière correction facile à retrouver.
- Professeur, rendre les devoirs à corriger accessibles depuis l’accueil et distinguer les nouveaux essais.
- Enregistrement, proposer un fichier si le micro est indisponible. Prévoir écoute, envoi, interruption, reprise, confirmation et protection à la sortie.
- Ne pas communiquer l’état uniquement par la couleur. Vérifier aussi les états vide, chargement, erreur et accès limité.

Ces critères guident la recette. Les captures locales ne certifient ni les illustrations déployées ni la conformité de chaque largeur.
