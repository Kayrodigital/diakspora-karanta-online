#!/usr/bin/env bash
# Isolated test ONLY. The production URL is never read by this script.
set -euo pipefail
umask 077
dir="${1:?Indiquer le répertoire privé de sauvegarde}"
base="$(cd "$(dirname "$0")" && pwd)"
cd "$dir"
shasum -a 256 -c SHA256SUMS
for f in roles.sql schema.sql data.sql; do test -s "$f"; done
# Fixed, local-only, disposable Supabase PostgreSQL container. No remote Docker daemon.
unset DOCKER_HOST DOCKER_CONTEXT
container=supabase_db_karanta_restore
endpoint=$(docker context inspect --format '{{.Endpoints.docker.Host}}')
[[ "$endpoint" == unix://* ]] || { echo "Docker local requis"; exit 1; }
[[ "$(docker inspect -f '{{.HostConfig.NetworkMode}}' "$container")" == none ]] || { echo "Isoler le conteneur de restauration du réseau"; exit 1; }
db=(docker exec -i "$container" psql -X -h /var/run/postgresql -U postgres -d postgres -v ON_ERROR_STOP=1)
[[ "$("${db[@]}" -Atc "select current_setting('server_version_num')::int/10000=17 and to_regclass('public.organizations') is null and not exists(select from auth.users) and not exists(select from storage.objects)")" == t ]] || { echo "Instance Supabase PG17 vierge requise"; exit 1; }
# The files must come only from the user's own trusted export. Do not send psql output to chat.
{
 printf 'BEGIN;\n'
 cat roles.sql; printf '\n'; cat schema.sql
 printf '\nSET LOCAL session_replication_role = replica;\n'
 cat data.sql
 printf '\nSET LOCAL session_replication_role = origin;\n'
 printf 'SET LOCAL search_path = public, extensions, pg_catalog;\n'
 cat <<'SQL'
do $$begin
 if not exists(select from public.organizations where id='390a6abd-8712-490c-8f8d-846165bf9f9f')
 or exists(select from public.organizations where id='889bf42c-6b84-480b-9cda-8a5b47046eee')
 or (select count(*) from auth.users)<>3
 or (select count(*) from public.lesson_notes)<>1
 or (select count(*) from public.profile_session_progress)<>1
 or (select count(*) from public.quizzes)<>60
 or (select count(*) from public.quiz_questions)<>297
 or (select count(*) from public.quiz_attempts)<>1
 or (select count(distinct external_url) from public.lesson_resources where resource_type='youtube' and status='active' and distribution_authorized and access_tier='free')<>57
 then raise exception 'Écart avec la production du 20/12/2026. Vérifier les totaux avant toute suite.';end if;
end$$;
SQL
 for service in study invitation feedback services; do cat "$base/${service}_candidate.sql"; printf '\n'; done
 for correctif in textes_classe report_email; do cat "$base/correctif_${correctif}.sql"; printf '\n'; done
 echo "SET LOCAL karanta.release_stage='draft_import_confirmed';"
 cat "$base/../l2101/catalogue_drafts_candidate.sql"
 echo "SET LOCAL karanta.release_stage='publish_catalogue_confirmed';"
 cat "$base/../l2101/catalogue_publish_candidate.sql"
 echo "SET LOCAL karanta.release_stage='assign_teacher_publisher';"
 cat "$base/assignment_candidate.sql" "$base/restore_rehearsal.sql"
 echo "ROLLBACK;" 
} | "${db[@]}" > restore-private.log 2>&1 || { echo "Restauration échouée. Consulter le journal privé local."; exit 1; }
grep -qx 'ROLLBACK' restore-private.log || exit 1
echo "Contrôles de restauration réussis, transaction annulée. Vérifier aussi les paramètres hors base."
