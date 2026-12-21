-- Isolation entre familles et organisations sur copie locale. Lancer via rehearse_native.py (ROLLBACK).
do $iso$
declare
 org constant uuid:='390a6abd-8712-490c-8f8d-846165bf9f9f';
 ea uuid:=current_setting('karanta.test_child')::uuid; pa uuid:=current_setting('karanta.test_parent')::uuid; t uuid;
 eb uuid:=gen_random_uuid(); pb uuid:=gen_random_uuid(); org2 uuid:=gen_random_uuid();
 o2 uuid:=gen_random_uuid(); t2 uuid:=gen_random_uuid(); e2 uuid:=gen_random_uuid();
 who uuid; sid uuid; rid uuid; lid uuid; note uuid; prog uuid; n integer; denied boolean; hist integer; rpc text; k integer;
begin
 select actor into strict t from private.kv3_23_staff where kind='teacher' and active;
 foreach who in array array[eb,pb,o2,t2,e2] loop
  insert into auth.users(id,email,email_confirmed_at) values(who,who::text||'@example.test',now());
 end loop;
 insert into public.organizations(id,name,slug) values(org2,'Organisation fictive',org2::text);
 update public.profiles set organization_id=org,profile_type=case when id=eb then 'learner' else 'adult' end where id in(eb,pb);
 update public.profiles set organization_id=org2,profile_type=case when id=e2 then 'learner' else 'adult' end where id in(o2,t2,e2);
 insert into public.organization_memberships(organization_id,user_id,role) values(org,eb,'learner'),(org,pb,'parent'),(org2,o2,'owner'),(org2,t2,'teacher'),(org2,e2,'learner');
 insert into public.learner_profiles(organization_id,user_id,guardian_user_id,profile_id,full_name,birth_date) values(org,eb,pb,eb,'Famille B fictive',current_date-interval '12 years'),(org2,e2,null,e2,'Autre organisation',current_date-interval '20 years');
 insert into public.family_relationships(organization_id,parent_user_id,learner_user_id,parent_profile_id,child_profile_id) values(org,pb,eb,pb,eb);
 select s.id,s.lesson_id,r.id into strict sid,lid,rid from public.sessions s join public.lesson_resources r on r.session_id=s.id
 where r.organization_id=org and r.resource_type='youtube' and private.kv3_free_resource(r.id) order by r.id limit 1;

 -- Réussites : l'élève A écrit, son parent suit la progression.
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',ea,'role','authenticated')::text,true);
 insert into public.lesson_notes(organization_id,user_id,lesson_id,body) values(org,ea,lid,'Note fictive A') returning id into note;
 insert into public.profile_session_progress(organization_id,profile_id,session_id,status) values(org,ea,sid,'in_progress') returning id into prog;
 perform public.qa_study_v3(ea,'position',sid,rid,30);
 perform set_config('request.jwt.claims',jsonb_build_object('sub',pa,'role','authenticated')::text,true);
 if not exists(select from public.profile_session_progress where id=prog) then raise exception 'Parent A sans progression';end if;
 if jsonb_array_length(public.qa_study_v3(ea,'list'))<>1 then raise exception 'Parent A sans reprise';end if;

 -- Refus : famille B et toute l'autre organisation, sur les données de A et sur l'historique réel.
 foreach who in array array[eb,pb,o2,t2,e2] loop
  k:=array_position(array[eb,pb,o2,t2,e2],who);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',who,'role','authenticated')::text,true);
  select (select count(*) from public.lesson_notes)+(select count(*) from public.profile_session_progress)+(select count(*) from public.quiz_attempts)+(select count(*) from public.quiz_answers) into n;
  if n<>0 then raise exception 'Acteur % : % lignes privées visibles',k,n;end if;
  if exists(select from public.profiles where id in(ea,pa,t)) then raise exception 'Acteur % : profil exposé',k;end if;
  if exists(select from public.learner_profiles where user_id=ea) then raise exception 'Acteur % : élève exposé',k;end if;
  if exists(select from public.family_relationships where child_profile_id=ea) then raise exception 'Acteur % : famille exposée',k;end if;
  if k>2 and exists(select from public.organization_memberships where organization_id=org) then raise exception 'Acteur % : membres exposés',k;end if;
  if k>2 and exists(select from public.cohorts where organization_id=org) then raise exception 'Acteur % : classe exposée',k;end if;
  update public.profile_session_progress set status='completed' where id=prog; get diagnostics n=row_count;
  if n<>0 then raise exception 'Acteur % : progression modifiable',k;end if;
  update public.lesson_notes set body='x' where id=note; get diagnostics n=row_count;
  if n<>0 then raise exception 'Acteur % : note modifiable',k;end if;
  delete from public.lesson_notes where id=note; get diagnostics n=row_count;
  if n<>0 then raise exception 'Acteur % : note supprimable',k;end if;
  denied:=false;begin insert into public.profile_session_progress(organization_id,profile_id,session_id) values(org,ea,sid);exception when insufficient_privilege or raise_exception then denied:=true;end;
  if not denied then raise exception 'Acteur % : progression créée pour A',k;end if;
  foreach rpc in array array[
   format('select public.qa_study_v3(%L,''list'')',ea), format('select public.qa_classes_v3(''list'',jsonb_build_object(''profile'',%L))',ea),
   format('select public.qa26_review_list(%L)',ea), 'select public.qa_team_v3()', 'select public.qa28_admin()',
   'select public.qa282_beta(''list'')', 'select public.qa29_feedback(''list'')'] loop
   denied:=false;begin execute rpc;exception when insufficient_privilege or raise_exception then denied:=true;end;
   if not denied then raise exception 'Acteur % : RPC acceptée : %',k,left(rpc,32);end if;
  end loop;
  if k>2 then
   denied:=false;begin perform public.qa29_feedback('submit','{"category":"cours","rating":4,"message":"Autre organisation"}');exception when insufficient_privilege then denied:=true;end;
   if not denied then raise exception 'Acteur % : retour accepté',k;end if;
  end if;
 end loop;

 -- Professeur affecté : progression de sa classe visible, notes privées invisibles, administration refusée.
 perform set_config('request.jwt.claims',jsonb_build_object('sub',t,'role','authenticated')::text,true);
 if not exists(select from public.profile_session_progress where id=prog) then raise exception 'Professeur sans progression de sa classe';end if;
 if exists(select from public.lesson_notes where id=note) then raise exception 'Note privée visible du professeur';end if;
 if exists(select from public.learner_profiles where user_id in(eb,e2)) then raise exception 'Élève hors classe visible du professeur';end if;
 denied:=false;begin perform public.qa28_admin();exception when insufficient_privilege then denied:=true;end;
 if not denied then raise exception 'Administration ouverte au professeur';end if;
 reset role;

 -- Anonyme : catalogue seul.
 perform set_config('request.jwt.claims','{}',true);
 set local role anon;
 foreach rpc in array array['public.lesson_notes','public.profile_session_progress','public.quiz_attempts','public.learner_profiles','public.family_relationships','public.profiles','public.organization_memberships'] loop
  begin execute format('select count(*) from %s',rpc) into n;exception when insufficient_privilege then n:=0;end;
  if n<>0 then raise exception 'Anonyme : % exposée',rpc;end if;
 end loop;
 reset role;
end$iso$;
