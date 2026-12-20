-- Exécuter uniquement en QA, dans la transaction du candidat remappé.
do $$
declare org constant uuid:='889bf42c-6b84-480b-9cda-8a5b47046eee';
 actor uuid; pr uuid; teacher uuid; sid uuid; rid uuid; denied boolean;
begin
 select lp.user_id,lp.profile_id into strict actor,pr from public.learner_profiles lp
 join public.learner_cohort_memberships lm on lm.learner_id=lp.id join private.qa24_groups g on g.id=lm.cohort_id
 where g.pilot and lm.status='active';
 select m.user_id into strict teacher from public.organization_memberships m where m.organization_id=org and m.role='teacher' and m.status='active' limit 1;
 select s.id,r.id into strict sid,rid from public.sessions s join public.lesson_resources r on r.session_id=s.id 
 where r.organization_id=org and r.resource_type='youtube' and private.kv3_free_resource(r.id) limit 1;
 if has_function_privilege('anon','public.qa_study_v3(uuid,text,uuid,uuid,integer,text)','execute')
 or has_table_privilege('authenticated','private.kv3_study','select')
 or has_table_privilege('authenticated','private.kv3_study','insert')
 then raise exception 'Privilèges excessifs'; end if;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
 perform public.qa_study_v3(pr,'position',sid,rid,42);
 denied:=false;begin perform public.qa_study_v3(pr,'position',sid,rid,-1);exception when invalid_parameter_value then denied:=true;end;
 if not denied then raise exception 'Position négative acceptée';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',teacher,'role','authenticated')::text,true);
 denied:=false;begin perform public.qa_study_v3(pr,'list');exception when raise_exception then denied:=true;end;
 if not denied then raise exception 'Lecture par un professeur sans droit de profil';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',gen_random_uuid(),'role','authenticated')::text,true);
 denied:=false;begin perform public.qa_study_v3(pr,'list');exception when raise_exception then denied:=true;end;
 if not denied then raise exception 'Lecture par un non-membre';end if;
 reset role;
 update public.lesson_resources set distribution_authorized=false where id=rid;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
 denied:=false;begin perform public.qa_study_v3(pr,'position',sid,rid,10);exception when others then denied:=true;end;
 if not denied then raise exception 'Vidéo non autorisée acceptée';end if;
 reset role;
end$$;
