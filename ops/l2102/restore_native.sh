#!/usr/bin/env bash
# L2.10.2 - Restauration native (sans Docker) de la sauvegarde Karanta dans une base JETABLE
# d'une instance Supabase locale. Cible exclusive : 127.0.0.1. Aucun secret affiché ni enregistré.
# Usage : bash ops/l2102/restore_native.sh <port-local> <dossier-sauvegarde>
# Le mot de passe de supabase_admin est lu sans écho (ou via PGPASSWORD déjà défini dans votre shell).
set -euo pipefail
umask 077
PORT="${1:?Port PostgreSQL local requis}"
dir="${2:?Dossier de sauvegarde requis}"
[[ "$PORT" =~ ^[0-9]{2,5}$ ]] || { echo "Port invalide"; exit 1; }
base="$(cd "$(dirname "$0")" && pwd)"
export PATH="$(brew --prefix libpq@17)/bin:$PATH"
cd "$dir"
shasum -a 256 -c SHA256SUMS
test -s karanta.dump
# 1. La cible doit écouter sur la boucle locale uniquement.
lsof -nP -iTCP:"$PORT" -sTCP:LISTEN | grep -E '127\.0\.0\.1|\[::1\]|localhost' >/dev/null \
  || { echo "Rien n'écoute sur 127.0.0.1:$PORT : arrêt."; exit 1; }
export PGHOST=127.0.0.1 PGPORT="$PORT" PGUSER=supabase_admin PGCONNECT_TIMEOUT=10
if [ -z "${PGPASSWORD:-}" ]; then read -rsp "Mot de passe supabase_admin (instance LOCALE) : " PGPASSWORD; echo; export PGPASSWORD; fi
q() { psql -X -q -At -v ON_ERROR_STOP=1 -d "$1" -c "$2"; }
[[ "$(q postgres "select inet_server_addr()::text like '127.0.0.1%' and current_setting('server_version_num')::int/10000=17 and (select rolsuper from pg_roles where rolname=current_user)")" == t ]] \
  || { echo "Cible non locale, pas PG17, ou supabase_admin non superutilisateur : arrêt."; exit 1; }
# 2. Rôles propriétaires présents ? (hors entrées EXTENSION)
pg_restore -l karanta.dump > restauration-native.list
owners=$(grep -v '^;' restauration-native.list | grep -v ' EXTENSION ' | awk '{print $NF}' | sort -u)
missing=""
for r in $owners; do [[ "$(q postgres "select exists(select from pg_roles where rolname='$r')")" == t ]] || missing="$missing $r"; done
[ -z "$missing" ] || { echo "Rôles absents de l'instance locale :$missing"; exit 1; }
# 3. Exclusion précise de pg_cron (réservé à la base postgres) et de ses dépendances.
grep -v '^;' restauration-native.list | grep -E ' EXTENSION - pg_cron| COMMENT - EXTENSION pg_cron| ACL - SCHEMA cron | ACL cron | TABLE DATA cron | SEQUENCE SET cron | DEFAULT ACL cron ' > restauration-native-exclusions.list || true
echo "Entrées exclues (pg_cron et schéma cron) : $(wc -l < restauration-native-exclusions.list)"
grep -v -x -F -f restauration-native-exclusions.list restauration-native.list > restauration-native-filtre.list
# 4. Base neuve, restauration en une transaction, arrêt à la première erreur, propriétaires et droits conservés.
DB="karanta_verification_$(date +%H%M%S)"
[[ "$(q postgres "select exists(select from pg_database where datname='$DB')")" == f ]]
# Propriétaire postgres, comme en production (pg_database_owner en dépend).
q postgres "create database $DB owner postgres template template0"
pg_restore -L restauration-native-filtre.list --single-transaction --exit-on-error -d "$DB" karanta.dump > restauration-native.log 2>&1 \
  || { echo "Restauration échouée. Première erreur :"; grep -m1 -A3 'error' restauration-native.log; exit 1; }
echo "Restauration OK dans $DB"
# 5. Contrôles agrégés (aucune donnée individuelle).
psql -X -v ON_ERROR_STOP=1 -d "$DB" <<'SQL' | tee verification-donnees.log
select 'auth.users' k, count(*) from auth.users
union all select 'lesson_notes', count(*) from public.lesson_notes
union all select 'profile_session_progress', count(*) from public.profile_session_progress
union all select 'quizzes', count(*) from public.quizzes
union all select 'quiz_questions', count(*) from public.quiz_questions
union all select 'quiz_attempts', count(*) from public.quiz_attempts
union all select 'videos_akhdari_gratuites', count(distinct external_url) from public.lesson_resources where resource_type='youtube' and status='active' and distribution_authorized and access_tier='free'
union all select 'fonctions_hors_cron_referencant_cron', count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname<>'cron' and p.prosrc ~ '\mcron\.';
select 'proprietaire_schema_'||nspname k, pg_get_userbyid(nspowner) from pg_namespace where nspname in ('auth','storage','realtime','extensions','public','graphql_public','vault') order by 1;
SQL
# 6. Rejeu des migrations V3 en transaction annulée (ROLLBACK), comme restore_check.sh.
# Exécution sous postgres, comme en production : un superutilisateur masquerait les refus de droits.
{
 echo 'SET SESSION AUTHORIZATION postgres;'
 bash "$base/migration_sequence.sh" annuler "$base/restore_rehearsal.sql"
} | psql -X -v ON_ERROR_STOP=1 -d "$DB" > migration-native.log 2>&1 \
  || { echo "Rejeu migration échoué. Première erreur :"; grep -m1 -A3 -i 'error' migration-native.log; exit 1; }
grep -qx 'ROLLBACK' migration-native.log && echo "Rejeu migration OK (transaction annulée). Base conservée : $DB"
