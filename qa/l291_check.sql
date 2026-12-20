begin;
do $$
declare org constant uuid:='889bf42c-6b84-480b-9cda-8a5b47046eee'; a uuid; e uuid; pa uuid; t uuid; p uuid; actor uuid; denied boolean; payload jsonb:='{"category":"navigation","rating":4,"message":"Recette L291 transaction fictive"}'; info jsonb;
begin
 select u.id into strict a from auth.users u join public.organization_memberships m on m.user_id=u.id where lower(u.email)='booba.shakur@gmail.com' and u.email_confirmed_at is not null and m.organization_id=org and m.role='admin' and m.status='active';
 select lp.user_id,lp.guardian_user_id,lp.profile_id into strict e,pa,p from public.learner_profiles lp join public.learner_cohort_memberships lm on lm.learner_id=lp.id join private.qa24_groups g on g.id=lm.cohort_id where g.pilot and lm.status='active' and lp.guardian_user_id is not null;
 select s.actor into strict t from private.qa23_staff s where kind='teacher' and active;
 if e is null or pa is null or t is null or (select count(*) from auth.users where id in(e,pa,t) and email_confirmed_at is not null)<>3 then raise exception 'Trois comptes distincts confirmes requis';end if;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',a,'role','authenticated')::text,true);
 if not coalesce((public.qa28_admin('access')->>'admin')::boolean,false) then raise exception 'admin';end if;
 perform public.qa28_admin('list'); perform public.qa282_beta('list'); perform public.qa29_feedback('list');
 foreach actor in array array[e,pa,t] loop
   perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
   if coalesce((public.qa28_admin('access')->>'admin')::boolean,false) then raise exception 'role';end if;
   denied:=false;begin perform public.qa29_feedback('list');exception when insufficient_privilege then denied:=true;end;if not denied then raise exception 'lecture feedback';end if;
   perform public.qa29_feedback('submit',payload);
   if actor=t then
     info:=public.qa_team_v3('list','{}');
     if info->>'role' <> 'teacher' then raise exception 'professeur';end if;
     perform public.qa_classes_v3('list');
   else
     perform public.qa_study_v3(p,'list');
     perform public.qa_classes_v3('list',jsonb_build_object('profile',p));
   end if;
 end loop;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',a,'role','authenticated')::text,true);
 if (select count(*) from jsonb_array_elements(public.qa29_feedback('list')->'feedback') x where x->>'message'=payload->>'message')<>3 then raise exception 'retours';end if;
 reset role;
end$$;
rollback;
select 'PASS compte administrateur confirme, eleve, parent, professeur, 3 retours et refus' as result;
