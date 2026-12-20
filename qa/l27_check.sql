-- Recette sur données QA et fixtures transactionnelles. Aucun envoi ni changement permanent.
begin;
do $$
declare
 org uuid; e uuid; pa uuid; t uuid; ass uuid; pr uuid; l uuid; c uuid; old_class uuid; old_live uuid; v uuid;
 outsider uuid:=gen_random_uuid(); parent2 uuid:=gen_random_uuid(); other_learner uuid;
 sid uuid; qid uuid; q1 uuid; concept_key text; first_id uuid; far_id uuid;
 initial_key text; correction_key text; review_key text; teacher_key text; stats jsonb; prefs jsonb;
 failed boolean; one_row integer; ver integer; progress_id uuid;
begin
 select co.organization_id into strict org from private.qa24_groups g join public.cohorts co on co.id=g.id where g.pilot;
 select lp.id,lp.user_id,lp.guardian_user_id,lp.profile_id into strict l,e,pa,pr from public.learner_profiles lp
 join public.learner_cohort_memberships lm on lm.learner_id=lp.id join private.qa24_groups g on g.id=lm.cohort_id where g.pilot and lm.status='active';
 select actor into strict t from private.qa23_staff where kind='teacher' and active;
 select actor into strict ass from private.qa23_staff where kind='assistant' and active;
 select m.cohort_id,m.id,w.id into strict old_class,old_live,v from private.qa24_voice w join public.live_sessions m on m.id=w.lesson
 where w.learner=l and w.correction is not null and exists(select from storage.objects o where o.bucket_id='homework' and o.name=w.correction)
 and exists(select from storage.objects o where o.bucket_id='homework' and o.name=w.path);
 select s.id,s.version,q.id into strict sid,ver,qid from public.sessions s join public.activities a on a.session_id=s.id join public.quizzes q on q.activity_id=a.id where s.title like 'Introduction au tajwid —%';
 select q.id,m.concept into q1,concept_key from public.quiz_questions q join private.qa26_questions m on m.question_id=q.id where q.quiz_id=qid order by q.order_index limit 1;
 delete from private.qa27_reads where user_id in(e,pa,t);
 delete from private.qa27_preferences where user_id in(e,pa,t);
 insert into private.qa26_review_state(profile_id,concept,question_id,streak,attempts,errors,next_due,last_correct)
 values(pr,concept_key,q1,0,1,1,now()-interval '10 minutes',false)
 on conflict(profile_id,concept) do update set question_id=excluded.question_id,next_due=excluded.next_due;
 update private.qa24_voice set sent_at=now()-interval '10 minutes',corrected_at=now()-interval '5 minutes' where id=v;
 insert into public.session_attendance(organization_id,live_session_id,learner_id,status,recorded_by)
 values(org,old_live,l,'unexcused_absence',t)
 on conflict(live_session_id,learner_id) do update set status=excluded.status,recorded_at=now();
 -- Second foyer sans login permanent, relation et profil créés dans la transaction.
 insert into auth.users(id,email) values(outsider,outsider::text||'@example.test'),(parent2,parent2::text||'@example.test');
 update public.profiles set organization_id=org,profile_type=case when id=outsider then 'learner' else 'adult' end where id in(outsider,parent2);
 insert into public.organization_memberships(organization_id,user_id,role) values(org,outsider,'learner'),(org,parent2,'parent');
 insert into public.learner_profiles(organization_id,user_id,guardian_user_id,profile_id,full_name,birth_date)
 values(org,outsider,parent2,outsider,'Second foyer QA',current_date-interval '12 years') returning id into other_learner;
 insert into public.family_relationships(organization_id,parent_user_id,learner_user_id,parent_profile_id,child_profile_id)
 values(org,parent2,outsider,parent2,outsider);
 -- Anonyme et accès aux tables privées bloqués.
 set local role anon;
 failed:=false;begin perform public.qa27_center();exception when insufficient_privilege then failed:=true;end;
 if not failed then raise exception 'Anonyme accepté';end if;
 reset role;
 if has_table_privilege('authenticated','private.qa27_preferences','select') or has_table_privilege('authenticated','private.qa27_reads','insert')
 or has_function_privilege('anon','private.qa27_rpc(text,jsonb)','execute') or has_function_privilege('authenticated','private.qa27_events(uuid,jsonb)','execute') then raise exception 'Droits excessifs';end if;
 -- Professeur : planifier deux séances par le service canonique, sans diffusion de liens.
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',t,'role','authenticated')::text,true);
 first_id:=(public.qa_classes_v3('schedule',jsonb_build_object('group',old_class,'title','QA L27 imminent','start',now()+interval '45 minutes','minutes',30,'link','https://meet.google.com/test-l27','task','Exercice QA'))->>'id')::uuid;
 far_id:=(public.qa_classes_v3('schedule',jsonb_build_object('group',old_class,'title','QA L27 éloigné','start',now()+interval '6 hours','minutes',30))->>'id')::uuid;
 stats:=public.qa27_center();
 if not exists(select from jsonb_array_elements(stats->'items') x where x->>'body'='QA L27 imminent' and x->>'kind'='live')
 or exists(select from jsonb_array_elements(stats->'items') x where x->>'body'='QA L27 éloigné' or x->>'kind' in('attendance','review','validation','correction'))
 or stats::text like '%meet.google.com%' or stats::text like '%qa24/%' then raise exception 'Périmètre professeur erroné';end if;
 -- Élève : due, live et correction; jamais l'alerte parent.
 perform set_config('request.jwt.claims',jsonb_build_object('sub',e,'role','authenticated')::text,true);
 stats:=public.qa27_center();
 select x->>'id' into initial_key from jsonb_array_elements(stats->'items') x where x->>'body'='QA L27 imminent';
 select x->>'id' into review_key from jsonb_array_elements(stats->'items') x where x->>'kind'='review' and x->>'profile'=pr::text;
 select x->>'id' into correction_key from jsonb_array_elements(stats->'items') x where x->>'kind'='correction';
 if initial_key is null or review_key is null or correction_key is null or exists(select from jsonb_array_elements(stats->'items') x where x->>'kind' in('attendance','validation','homework') or x->>'body'='QA L27 éloigné') or stats::text like '%meet.google.com%' or stats::text like '%qa24/%' then raise exception 'Notifications élève manquantes ou excessives';end if;
 perform public.qa27_center('read',jsonb_build_object('id',initial_key));
 stats:=public.qa27_center('read',jsonb_build_object('id',initial_key));
 if not exists(select from jsonb_array_elements(stats->'items') x where x->>'id'=initial_key and x->>'read_at' is not null) then raise exception 'Lu non conservé';end if;
 -- Parent : mêmes événements de l'enfant, état de lecture indépendant, suivi parental.
 perform set_config('request.jwt.claims',jsonb_build_object('sub',pa,'role','authenticated')::text,true);
 stats:=public.qa27_center();
 if not exists(select from jsonb_array_elements(stats->'items') x where x->>'id'=initial_key and x->>'read_at' is null and (x->>'is_child')::boolean and x->>'subject' is not null)
 or not exists(select from jsonb_array_elements(stats->'items') x where x->>'kind'='attendance' and x->>'profile'=pr::text)
 or not exists(select from jsonb_array_elements(stats->'items') x where x->>'id'=correction_key)
 or not exists(select from jsonb_array_elements(stats->'items') x where x->>'id'=review_key) then raise exception 'Suivi parental ou isolation lecture';end if;
 stats:=public.qa27_center('read_all');
 if (stats->>'unread')::int<>0 then raise exception 'Tout lire incomplet';end if;
 stats:=public.qa27_center('unread',jsonb_build_object('id',initial_key));
 if (stats->>'unread')::int<>1 then raise exception 'Non lu non enregistré';end if;
 prefs:=stats->'preferences';
 stats:=public.qa27_center('settings',prefs||'{"lead_minutes":1440,"parent":false,"revision":false,"homework":false}'::jsonb);
 if not exists(select from jsonb_array_elements(stats->'items') x where x->>'body'='QA L27 éloigné')
 or exists(select from jsonb_array_elements(stats->'items') x where x->>'kind' in('attendance','validation','review','correction')) then raise exception 'Préférences non appliquées';end if;
 failed:=false;begin perform public.qa27_center('settings',prefs||'{"lead_minutes":-15}'::jsonb);exception when invalid_parameter_value then failed:=true;end;
 if not failed then raise exception 'Préférences invalides acceptées';end if;
 perform public.qa27_center('settings',prefs);
 -- Préférences parent indépendantes de l'élève.
 perform set_config('request.jwt.claims',jsonb_build_object('sub',e,'role','authenticated')::text,true);
 stats:=public.qa27_center();
 if (stats->'preferences'->>'lead_minutes')::int<>60 or not (stats->'preferences'->>'revision')::boolean then raise exception 'Préférences mutualisées';end if;
 -- Deuxième foyer : refus du même identifiant et absence de données.
 perform set_config('request.jwt.claims',jsonb_build_object('sub',parent2,'role','authenticated')::text,true);
 stats:=public.qa27_center();
 if (stats->>'total')::int<>0 then raise exception 'Fuite famille';end if;
 failed:=false;begin perform public.qa27_center('read',jsonb_build_object('id',initial_key));exception when insufficient_privilege then failed:=true;end;
 if not failed then raise exception 'Mutation autre foyer';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',ass,'role','authenticated')::text,true);
 failed:=false;begin perform public.qa27_center();exception when insufficient_privilege then failed:=true;end;
 if not failed then raise exception 'Accès assistant non prévu';end if;
 reset role;
 if (select count(*) from private.qa27_reads r where r.user_id=e and r.event_id=initial_key)<>1 then raise exception 'Lecture dupliquée';end if;
 -- Une validation réelle de la séance remonte au parent, pas au professeur.
 update public.sessions set requires_validation=true where id=sid returning version into ver;
 delete from public.profile_session_progress p where p.profile_id=pr and p.session_id=sid;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',e,'role','authenticated')::text,true);
 insert into public.profile_session_progress(organization_id,profile_id,session_id) values(org,pr,sid) returning id into progress_id;
 update public.profile_session_progress set status='completed' where id=progress_id;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',t,'role','authenticated')::text,true);
 perform public.qa_team_v3('validate',jsonb_build_object('id',progress_id,'version',ver));
 perform set_config('request.jwt.claims',jsonb_build_object('sub',pa,'role','authenticated')::text,true);
 stats:=public.qa27_center();
 if not exists(select from jsonb_array_elements(stats->'items') x where x->>'kind'='validation' and x->>'profile'=pr::text) then raise exception 'Validation absente du suivi parental';end if;
 reset role;
 -- Correction retirée : la correction disparaît, le devoir est visible au seul enseignant attribué.
 update private.qa24_voice set correction=null,corrected_by=null,corrected_at=null where id=v;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',t,'role','authenticated')::text,true);
 stats:=public.qa27_center();
 select x->>'id' into teacher_key from jsonb_array_elements(stats->'items') x where x->>'kind'='homework' limit 1;
 if teacher_key is null then raise exception 'Devoir enseignant absent';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',pa,'role','authenticated')::text,true);
 if exists(select from jsonb_array_elements(public.qa27_center()->'items') x where x->>'id' in(correction_key,teacher_key)) then raise exception 'Correction retirée ou devoir exposé';end if;
 -- Report et annulation : nouvelle clé, jamais de lien de réunion.
 perform set_config('request.jwt.claims',jsonb_build_object('sub',t,'role','authenticated')::text,true);
 perform public.qa_classes_v3('reschedule',jsonb_build_object('group',old_class,'lesson',first_id,'start',now()+interval '50 minutes','minutes',30,'link','https://meet.google.com/test-l27-new'));
 perform set_config('request.jwt.claims',jsonb_build_object('sub',e,'role','authenticated')::text,true);
 stats:=public.qa27_center();
 if exists(select from jsonb_array_elements(stats->'items') x where x->>'id'=initial_key) or not exists(select from jsonb_array_elements(stats->'items') x where x->>'body'='QA L27 imminent' and x->>'read_at' is null) then raise exception 'Report non détecté';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',t,'role','authenticated')::text,true);
 perform public.qa_classes_v3('cancel',jsonb_build_object('group',old_class,'lesson',first_id));
 perform set_config('request.jwt.claims',jsonb_build_object('sub',e,'role','authenticated')::text,true);
 if not exists(select from jsonb_array_elements(public.qa27_center()->'items') x where x->>'title'='Cours annulé' and x->>'body'='QA L27 imminent') then raise exception 'Annulation absente';end if;
 reset role;
 -- Contenu devenu Premium : la carte de révision n'est plus annoncée.
 update public.sessions set access_tier='premium' where id=sid;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',e,'role','authenticated')::text,true);
 if exists(select from jsonb_array_elements(public.qa27_center()->'items') x where x->>'id'=review_key) then raise exception 'Révision Premium exposée';end if;
 reset role;
 update public.sessions set access_tier='free' where id=sid;
 -- Retrait de la classe : plus de rappel de classe, même avec une ancienne clé.
 update public.learner_cohort_memberships set status='suspended' where cohort_id=old_class and learner_id=l;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',e,'role','authenticated')::text,true);
 if exists(select from jsonb_array_elements(public.qa27_center()->'items') x where x->>'body'='QA L27 imminent') then raise exception 'Rappel d’une classe retirée';end if;
 failed:=false;begin perform public.qa27_center('read',jsonb_build_object('id',initial_key));exception when insufficient_privilege then failed:=true;end;
 if not failed then raise exception 'Ancienne clé acceptée';end if;
 reset role;
 update public.family_relationships set status='revoked' where organization_id=org and parent_user_id=pa and child_profile_id=pr;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',pa,'role','authenticated')::text,true);
 stats:=public.qa27_center();
 if exists(select from jsonb_array_elements(stats->'items') x where x->>'profile'=pr::text) then raise exception 'Relation révoquée exposée';end if;
 reset role;
end$$;
rollback;
select 'PASS L2.7 — profils, événements, lecture, préférences, report, annulation et refus' as result;
