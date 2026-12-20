# Karanta V3 · Plan de recette bêta gratuite

Objectif : 10 à 20 testeurs adultes identifiés, accès contrôlé, retours qualitatifs sur téléphone et ordinateur. Les mineurs utilisent les profils familiaux existants uniquement. QA séparée, aucune transaction financière.

## Organisation

- Vague 1 : 3 adultes (un débutant, un autonome, un utilisateur mobile) pour vérifier la réception des e-mails, la connexion, la reprise et la collecte des retours.
- Vague 2 : 7 à 17 personnes supplémentaires, incluant selon disponibilité des parents et enseignants utilisant leurs rôles existants. Les invitations autonomes actuelles créent exclusivement un rôle élève adulte.
- Administrateur : espace Équipe → Administration → Utilisateurs → Inviter un élève adulte. Copier le message et le transmettre individuellement. Validité 7 jours. Dans l'onglet Bêta, suivre les invitations acceptées et traiter les retours.
- Chaque testeur utilise « Donner mon avis sur la bêta » en bas de page après connexion. Les problèmes de connexion sont à signaler directement à l'équipe par le canal d'invitation. Ne pas transmettre de mot de passe ni d'informations personnelles sur des enfants.

## Recette courte

| Parcours | Résultat attendu |
|---|---|
| Invitation adulte | Inscription avec adresse invitée, confirmation reçue, connexion et accès élève. |
| Adresse non invitée | Aucun accès pédagogique privé. |
| Mot de passe oublié | Message reçu, lien valide vers la QA, nouveau mot de passe, reconnexion. |
| Catalogue | Navigation disciplines, livres, séances, 57 éléments Al-Akhdari dans l'ordre, Nahou et Tajwid gratuits selon disponibilité. |
| Lecteur | Lecture vidéo, reprise, notes, état terminé distinct de validé. |
| Exercices | Réponse, correction, progression enregistrée. |
| Majliss | Écoute, reprise et favoris. |
| Parent | Sélection du profil enfant, suivi et devoirs, refus du replay externe pour les mineurs. |
| Équipe | Cours, contenus, validation et planning selon rôle. |
| Bêta | Retour envoyé, visible uniquement côté administration, changement d'état. |
| Mobile | Navigation, clavier, lisibilité, réseau faible, pas de défilement horizontal. |

## Avant d'élargir la vague

- Vérifier le routage des liens de confirmation et récupération vers une URL QA autorisée dans Supabase et l'accès Vercel externe via un lien de prévisualisation limité dans le temps. Ne pas modifier la protection du projet de production.
- Vérifier le SMTP QA : le service intégré Supabase limite l'envoi aux adresses de l'équipe, avec un quota de 2 e-mails par heure. Si nécessaire, configurer un SMTP dédié via un expéditeur vérifié (Brevo ou autre) uniquement sur la QA. Aucun secret dans GitHub.
- Tester la réception et l'activation d'un véritable compte invité, puis la récupération de mot de passe, et le parcours de l'administrateur.
- Recueillir les problèmes prioritaires avant d'augmenter le groupe : blocage de connexion, perte de progression, accès à un autre compte, média indisponible ou erreur majeure de navigation.
