-- L2.10.2 · Retour ciblé vers l'ancienne interface, base V3 conservée. Aucune donnée supprimée ni restaurée.
-- Réversible par reprise_interface.sql. Jouer en tant que postgres, avec ON_ERROR_STOP, dans une seule transaction.
--
-- 1. L'ancienne interface enregistre les liens de direct et de replay dans public.live_sessions. Deux déclencheurs V3 les
--    refusent pour la classe active, y compris lors d'un simple changement de statut d'un direct qui porte déjà un lien.
-- 2. Les textes de classe restent lisibles (même contenu que correctif_textes_classe.sql, sans effet s'il est déjà appliqué).
-- 3. Les e-mails des directs V3 pointent vers l'accueil : la page /v3/classe n'existe pas dans l'ancien site.
-- Les liens privés des directs planifiés dans la V3 ne sont PAS recopiés : l'ancienne interface les montrerait aux mineurs.
-- Le professeur ressaisit le lien des prochains directs. Les objets V3 et leurs données restent en place.
begin;
set local lock_timeout='5s';
do $$begin
 if to_regclass('private.kv3_24_groups') is null then raise exception 'Migration V3 absente : retour sans objet';end if;
end$$;
alter table public.live_sessions disable trigger kv3_242_no_public_room;
alter table public.live_sessions disable trigger kv3_282_guard;
alter policy kv3_qa_member_resource_guard on public.lesson_resources
using (
 private.can_edit_lesson(lesson_id)
 or private.kv3_can_read_resource(id)
 or (access_tier is null and private.can_view_session_resource(id))
);
do $$begin
 if (select count(*) from pg_trigger where tgrelid='public.live_sessions'::regclass and tgname in('kv3_242_no_public_room','kv3_282_guard') and tgenabled='D')<>2 then raise exception 'Retour incomplet';end if;
end$$;
do $mail$
declare d text:=pg_get_functiondef('public.claim_due_live_email_notifications(integer)'::regprocedure::oid);
begin
 if position($a$null::text /* retour : accueil du site */$a$ in d)>0 then return;end if;
 if position($a$'/v3/classe#direct='||coalesce(s.recurrence_group_id,s.id)::text$a$ in d)=0 then raise exception 'File d''e-mails inattendue : retour interrompu';end if;
 execute replace(d,$a$'/v3/classe#direct='||coalesce(s.recurrence_group_id,s.id)::text$a$,$b$null::text /* retour : accueil du site */$b$);
end$mail$;
commit;
