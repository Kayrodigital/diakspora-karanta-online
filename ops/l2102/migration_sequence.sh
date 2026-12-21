#!/usr/bin/env bash
# L2.10.2 · Séquence unique de la migration V3, correctifs compris. Écrit du SQL sur la sortie standard : ne se connecte à rien.
# Usage : bash ops/l2102/migration_sequence.sh annuler|valider [contrôle.sql ...] | psql -X -v ON_ERROR_STOP=1 ...
#   annuler : la transaction se termine par ROLLBACK (répétition). valider : elle se termine par COMMIT.
# À jouer sous postgres. Une seule transaction : la moindre erreur annule tout.
set -euo pipefail
case "${1:-}" in annuler) fin=ROLLBACK ;; valider) fin=COMMIT ;; *) echo "Préciser annuler ou valider" >&2; exit 1 ;; esac
shift
b="$(cd "$(dirname "$0")" && pwd)"
fichiers=("$b"/{study,invitation,feedback,services}_candidate.sql "$b"/correctif_textes_classe.sql "$b"/../release/{weekly_live,discipline_staff,weekly_invites,tafsir_import}.sql
 "$b"/../l2101/catalogue_{drafts,publish}_candidate.sql "$b/assignment_candidate.sql" "$@")
for f in "${fichiers[@]}"; do [ -s "$f" ] || { echo "Fichier absent : $f" >&2; exit 1; }; done
etape() { printf "SET LOCAL karanta.release_stage='%s';\n" "$1"; }
printf 'BEGIN;\nSET LOCAL search_path = public, extensions, pg_catalog;\n'
for s in study invitation feedback services; do cat "$b/${s}_candidate.sql"; echo; done
cat "$b/correctif_textes_classe.sql"; echo
etape draft_import_confirmed; cat "$b/../l2101/catalogue_drafts_candidate.sql"; echo
etape publish_catalogue_confirmed; cat "$b/../l2101/catalogue_publish_candidate.sql"; echo
etape assign_teacher_publisher; cat "$b/assignment_candidate.sql"; echo
etape public_release_confirmed
for s in weekly_live discipline_staff weekly_invites; do cat "$b/../release/$s.sql"; echo; done
printf "SET LOCAL karanta.tafsir_target='production';\n"
cat "$b/../release/tafsir_import.sql"; echo
for f in "$@"; do cat "$f"; echo; done
echo "$fin;"
