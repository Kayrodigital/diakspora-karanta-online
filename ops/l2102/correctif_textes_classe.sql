-- L2.10.2 · Correctif intégré à migration_sequence.sh : conserver les textes de classe historiques.
-- À jouer dans la transaction de migration, après services_candidate.sql, ou seul ensuite (rejouable).
--
-- Constat du 21/12/2026 : la garde restrictive V3 n'admet que les ressources gratuites et autorisées, ou accordées
-- individuellement. Les textes historiques n'ont ni access_tier ni autorisation de diffusion publique : l'élève de la classe
-- en perd 9 (7 de « Lire l'arabe », 2 d'Al-Akhdari) et le professeur 12, dont 3 ressources du cours archivé.
-- Le correctif rend ces seules ressources sans palier à la règle historique (private.can_view_session_resource, toujours appliquée par la
-- politique permissive) : appartenance à la classe exigée, rien pour les visiteurs, aucun changement pour gratuit et premium.
do $$begin
 if to_regprocedure('private.kv3_can_read_resource(uuid)') is null then raise exception 'Migration V3 absente';end if;
end$$;
alter policy kv3_qa_member_resource_guard on public.lesson_resources
using (
 private.can_edit_lesson(lesson_id)
 or private.kv3_can_read_resource(id)
 or (access_tier is null and private.can_view_session_resource(id))
);
