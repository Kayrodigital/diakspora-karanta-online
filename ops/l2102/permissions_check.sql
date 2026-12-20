-- QA only, run through rehearse_all.py inside its transaction.
do $checks$
declare org constant uuid:='889bf42c-6b84-480b-9cda-8a5b47046eee';
 actor uuid; note uuid; l uuid; other_org uuid:=gen_random_uuid(); blocked boolean;
begin
 if exists(select from pg_proc where pronamespace='public'::regnamespace and proname like 'qa%' and prosecdef) then raise exception 'RPC publique élevée';end if;
 if exists(select from pg_class where relnamespace='private'::regnamespace and relname like 'kv3%' and relkind='r' and
 (not relrowsecurity or has_table_privilege('authenticated',oid,'select,insert,update,delete') or has_table_privilege('anon',oid,'select,insert,update,delete'))) then raise exception 'Droits de table privée';end if;
 select lp.user_id into strict actor from public.learner_profiles lp join public.learner_cohort_memberships lm on lm.learner_id=lp.id join private.kv3_24_groups g on g.id=lm.cohort_id where g.pilot and lm.status='active';
 select id into strict l from public.lessons where organization_id=org and status='published' limit 1;
 insert into public.organizations(id,name,slug) values(other_org,'Organisation temporaire',other_org::text);
 insert into public.organization_memberships(organization_id,user_id,role,status) values(other_org,actor,'learner','active');
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
 blocked:=false;
 begin
  insert into public.lesson_notes(organization_id,user_id,lesson_id,body) values(other_org,actor,l,'Contrôle inter-organisation') returning id into note;
 exception when insufficient_privilege then blocked:=true;end;
 if not blocked then raise exception 'Note hors organisation autorisée';end if;
 reset role;
end $checks$;
