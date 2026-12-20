-- Test isolé sous les identités de la famille de recette. Annulation intégrale.
begin;
do $$
declare child uuid; guardian uuid; sid uuid; rid uuid; blocked boolean:=false;
begin
 select lm.profile_id,lp.guardian_user_id into strict child,guardian from public.learner_cohort_memberships lm
 join public.cohorts c on c.id=lm.cohort_id join public.learner_profiles lp on lp.id=lm.learner_id
 where c.name='Recette V3 • Famille pilote' and lp.user_id=lp.profile_id and lp.guardian_user_id is not null;
 select session_id,id into strict sid,rid from public.lesson_resources where session_id='891b3a4d-b651-59f7-b4e2-453d9903b4c9' and resource_type='youtube';
 if has_function_privilege('anon','public.qa_study_v3(uuid,text,uuid,uuid,integer,text)','EXECUTE') then raise exception 'accès anonyme';end if;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',child,'role','authenticated')::text,true);
 begin perform public.qa_study_v3(guardian); exception when others then blocked:=sqlerrm='Profil inaccessible'; end;
 if not blocked then raise exception 'isolation des profils';end if;
 for i in 1..10 loop
 perform public.qa_study_v3(child,'position',sid,rid,610-10*i);
 if (public.qa_study_v3(child)#>>'{0,seconds}')::int is distinct from 610-10*i then raise exception 'position erronée'; end if;
 end loop;
 perform public.qa_study_v3(child,'exercise',sid,null,null,'yes');
 perform public.qa_study_v3(child,'ask',sid,null,null,'Vérification transactionnelle');
 perform set_config('request.jwt.claims',jsonb_build_object('sub',guardian,'role','authenticated')::text,true);
 if not (public.qa_study_v3(child,'messages',sid)->'items' @> '[{"body":"Vérification transactionnelle"}]'::jsonb)
 or (public.qa_study_v3(child)#>>'{0,correct}') is distinct from 'true'
 then raise exception 'suivi familial'; end if;
end$$;
rollback;
