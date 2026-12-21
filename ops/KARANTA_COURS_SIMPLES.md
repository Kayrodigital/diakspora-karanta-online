# Cours et directs simples dans Karanta

Cette branche part de la prévisualisation V3 disponible et garde les correctifs locaux de la bascule hors de son périmètre. Aucun changement de base n’est requis pour son premier formulaire.

## Disponible sur cette branche

Le formulaire Planifier un direct réutilise le planning existant. Le professeur choisit Zoom ou Google Meet, ouvre le service pour créer la salle, puis colle le lien ou le message d’invitation WhatsApp. Le navigateur extrait un lien HTTPS autorisé. Le professeur peut choisir Français ou العربية dans le formulaire. L’arabe utilise le sens RTL, un texte agrandi et des champs adaptés au tactile. La préférence est mémorisée dans le navigateur. Les autres écrans de l’espace équipe restent en français.

Une séance avec salle ne peut plus perdre son lien via un champ vide lors d’un report. Si le lien n’est pas fourni par l’API du planning, le professeur recolle le lien à retenir. Le bouton professeur ouvre la salle pendant le créneau déjà défini par le serveur. L’événement .ics pointe vers la page des classes de Karanta et laisse le lien de visioconférence côté serveur. Un import .ics est ponctuel. L’utilisateur doit actualiser son événement après un report.

Le parseur ne récupère aucune donnée depuis WhatsApp. Test ciblé avec node qa/karanta_meeting_link_check.mjs.

## Série de directs et agenda

- Sur le même formulaire, le professeur choisit une séance unique ou une série hebdomadaire, un créneau, une durée, le fuseau de la classe et une date de fin. Afficher les prochaines dates avant validation.
- Conserver le lien réutilisable Zoom ou Meet côté serveur, dans une configuration privée de série. Donner aux élèves une adresse Karanta stable pour la classe et le bouton de la séance autorisée. Un lien de série est remplaçable sans changer l’adresse Karanta.
- Proposer la modification d’une occurrence ou des prochaines occurrences, l’annulation de la séance et l’arrêt de la série. Préserver les séances passées, les replays et les données de présence. Enregistrer les changements dans un lot transactionnel et réutiliser les notifications de report et d’annulation. Prévoir un aperçu des destinataires avant notification par série.
- Maintenir les contrôles d’affectation, de créneau, d’organisation et d’âge. Aucune URL privée Zoom ou Meet dans un calendrier exporté, un e-mail, une page anonyme ou un cache.
- Ajouter l’export .ics de la série. Pour les mises à jour automatiques, proposer séparément un abonnement agenda individuel révocable, sans URL de réunion, identité d’élève ni devoir. Le délai de rafraîchissement dépend du logiciel d’agenda.
- Préserver l’heure de la classe lors des changements d’heure. Tester notamment les classes dont les membres résident dans un autre fuseau, le changement d’une occurrence et les conflits de créneaux.

## Préparer une séance sur un seul écran

Le professeur ou l’assistant part de Cours → Nouvelle séance. L’écran affiche le cours, le chapitre, le titre, le texte bilingue, une zone Coller depuis WhatsApp et les pièces jointes. Le cours et le chapitre viennent du contexte déjà sélectionné. Ne redemander les champs de métadonnées qu’au moment où ils conditionnent une publication ou une validation.

- Un collage manuel en texte brut préserve les paragraphes et détecte les URL. L’utilisateur peut choisir lesquelles joindre. Les fichiers audio, vidéo et PDF peuvent être choisis sur le téléphone ou glissés sur ordinateur. Afficher la progression, les refus de format et le bouton de réessai.
- Un seul bouton Enregistrer le brouillon crée le contenu et rattache les fichiers et liens. Utiliser un dépôt privé temporaire dont l’accès dépend de l’affectation. Valider les fichiers côté serveur, finaliser le brouillon et les rattachements de façon atomique et rendre un double clic ou une relance sans doublons. Prévoir le nettoyage des dépôts abandonnés sans retirer de ressource publiée.
- Le rôle assistant peut préparer le brouillon dans ses cours attribués. La validation et la publication passent par le professeur habilité. Conserver la hiérarchie Discipline → Livre → Chapitre → Leçon → Séance → Ressource et les identifiants historiques.
- Traduire ensuite tous les écrans du professeur et de l’assistant avec le même vocabulaire simple. Utiliser RTL sur toute la page arabe, une taille de texte réglable, des contrôles tactiles et des dates lisibles. Conserver l’arabe du contenu même si l’interface est en français. Prévoir une relecture par un professeur arabophone, dont un essai sur téléphone.
