-- Assertions transactionnelles. Ni comptes ni classes de test persistants.
begin;
do $$
declare
 org uuid; t uuid; a uuid; e uuid; pa uuid; l uuid; pr uuid;
 outsider uuid:=gen_random_uuid(); parent2 uuid:=gen_random_uuid(); l2 uuid;
 cl uuid; s uuid; future uuid; ended uuid; args jsonb; info jsonb; course uuid; ped_session uuid;
 room constant text:='https://meet.google.com/qa-test-placeholder';
 bad boolean; progress_id uuid; foreign_progress uuid; res uuid; ver int; thread uuid; work jsonb;
begin
 select c.organization_id into strict org from private.qa24_groups q join public.cohorts c on c.id=q.id where q.pilot;
 select actor into strict t from private.qa23_staff where kind='teacher' and active;
 select actor into strict a from private.qa23_staff where kind='assistant' and active;
 select lp.id,lp.user_id,lp.guardian_user_id,lp.profile_id into strict l,e,pa,pr from public.learner_profiles lp
 join public.learner_cohort_memberships lm on lm.learner_id=lp.id join private.qa24_groups q on q.id=lm.cohort_id where q.pilot and lm.status='active';
 select c.id,s.id into strict course,ped_session from public.courses c join public.lessons le on le.course_id=c.id join public.sessions s on s.lesson_id=le.id
 where c.organization_id=org and c.title='Hidayat al-Mustafid fi Ahkam at-Tajwid' and s.id='31fe5d43-a524-4281-8b05-8ed232034c51';
 -- Second foyer avec relations distinctes, sans login permanent.
 insert into auth.users(id,email) values(outsider,outsider::text||'@example.test'),(parent2,parent2::text||'@example.test');
 update public.profiles set organization_id=org,profile_type=case when id=outsider then 'learner' else 'adult' end where id in (outsider,parent2);
 insert into public.organization_memberships(organization_id,user_id,role) values(org,outsider,'learner'),(org,parent2,'parent');
 insert into public.learner_profiles(organization_id,user_id,guardian_user_id,profile_id,full_name,birth_date)
 values(org,outsider,parent2,outsider,'Second foyer QA',current_date-interval '12 years') returning id into l2;
 insert into public.family_relationships(organization_id,parent_user_id,learner_user_id,parent_profile_id,child_profile_id)
 values(org,parent2,outsider,parent2,outsider);
 update public.learner_profiles set birth_date=current_date-interval '25 years' where id=l;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',t,'role','authenticated')::text,true);
 if not exists(select from jsonb_array_elements(public.qa_classes_v3()->'courses') c where c->>'id'=course::text) then raise exception 'Cours absent du choix';end if;
 bad:=false;begin perform public.qa_classes_v3('create','{"title":"Test sans cours"}');exception when others then bad:=sqlerrm='Cours non attribué';end;
 if not bad then raise exception 'Création sans cours';end if;
 cl:=(public.qa_classes_v3('create',jsonb_build_object('title','Test QA L242','course',course))->>'id')::uuid;
 args:=jsonb_build_object('group',cl,'learner',l);
 perform public.qa_classes_v3('admit',args);
 -- Un seul rattachement de l’élève pour vérifier que la nouvelle classe suffit.
 reset role;
 update public.learner_cohort_memberships set status='suspended' where learner_id=l and cohort_id<>cl;
 if not exists(select from public.course_cohorts cc where cc.cohort_id=cl and cc.course_id=course) then raise exception 'Rattachement absent';end if;
 if not private.can_validate_profile_session(pr,ped_session) or private.can_validate_profile_session(outsider,ped_session) then raise exception 'Validation inter-classe incorrecte';end if;
 select r.id into strict res from public.lesson_resources r where r.session_id=ped_session and r.resource_type='youtube' and r.status='active';
 update public.sessions set requires_validation=true where id=ped_session returning version into ver;
 delete from public.profile_session_progress where profile_id=pr and profile_session_progress.session_id=ped_session;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',e,'role','authenticated')::text,true);
 perform public.qa_study_v3(pr,'position',ped_session,res,12,null);
 if not exists(select from jsonb_array_elements(public.qa_study_v3(pr)) x where x->>'session_id'=ped_session::text and x->>'seconds'='12') then raise exception 'Reprise lecture incorrecte';end if;
 perform public.qa_study_v3(pr,'ask',ped_session,null,null,'Question de recette L242');
 insert into public.profile_session_progress(organization_id,profile_id,session_id) values(org,pr,ped_session) returning id into progress_id;
 update public.profile_session_progress set status='completed' where id=progress_id;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',outsider,'role','authenticated')::text,true);
 insert into public.profile_session_progress(organization_id,profile_id,session_id) values(org,outsider,ped_session) returning id into foreign_progress;
 update public.profile_session_progress set status='completed' where id=foreign_progress;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',t,'role','authenticated')::text,true);
 work:=public.qa_team_v3();
 if not exists(select from jsonb_array_elements(work->'checks') x where x->>'id'=progress_id::text) or exists(select from jsonb_array_elements(work->'checks') x where x->>'id'=foreign_progress::text) then raise exception 'File de validation incorrecte';end if;
 perform public.qa_team_v3('validate',jsonb_build_object('id',progress_id,'version',ver));
 bad:=false;begin perform public.qa_team_v3('validate',jsonb_build_object('id',foreign_progress,'version',ver));exception when others then bad:=sqlerrm='Validation indisponible';end;
 if not bad then raise exception 'Validation hors classe';end if;
 select (q->>'id')::uuid into strict thread from jsonb_array_elements(work->'questions') q where exists(select from jsonb_array_elements(q->'items') x where x->>'body'='Question de recette L242');
 perform public.qa_team_v3('reply',jsonb_build_object('id',thread,'body','Réponse de recette L242'));
 perform set_config('request.jwt.claims',jsonb_build_object('sub',pa,'role','authenticated')::text,true);
 if not exists(select from jsonb_array_elements(public.qa_study_v3(pr,'messages',ped_session)->'items') x where x->>'body'='Réponse de recette L242') then raise exception 'Réponse non reçue';end if;
 if not exists(select from public.profile_session_progress where id=progress_id and status='validated') then raise exception 'Validation non enregistrée';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',t,'role','authenticated')::text,true);
 s:=(public.qa_classes_v3('schedule',args||jsonb_build_object('title','Direct test','task','Lecture','link',room,'start',now()+interval '10 minutes','minutes',30))->>'id')::uuid;
 future:=(public.qa_classes_v3('schedule',args||jsonb_build_object('title','Futur test','link',room,'start',now()+interval '2 hours','minutes',30))->>'id')::uuid;
 ended:=(public.qa_classes_v3('schedule',args||jsonb_build_object('title','Passé test','link',room,'start',now()-interval '14 minutes','minutes',10))->>'id')::uuid;
 args:=args||jsonb_build_object('lesson',s);
 reset role;
 if exists(select from public.live_sessions where id in(s,future,ended) and join_url is not null) then raise exception 'Lien public trouvé';end if;
 bad:=false;begin update public.live_sessions set join_url=room where id=s;exception when others then bad:=sqlerrm like 'Lien privé%';end;
 if not bad then raise exception 'Écriture directe du lien acceptée';end if;
 set local role authenticated;
 -- Élève adulte, puis famille.
 perform set_config('request.jwt.claims',jsonb_build_object('sub',e,'role','authenticated')::text,true);
 select b into strict info from jsonb_array_elements(public.qa_classes_v3()->'groups') b where b->>'id'=cl::text;
 if exists(select from jsonb_array_elements(info->'lessons') x where x->>'link' is not null or x->>'hasLink'<>'true') then raise exception 'Fuite dans planning';end if;
 if public.qa_classes_v3('join',args)->>'link' is distinct from room then raise exception 'Direct adulte refusé';end if;
 bad:=false;begin perform public.qa_classes_v3('join',args||jsonb_build_object('lesson',future));exception when others then bad:=sqlerrm='Salle indisponible ou hors créneau';end;
 if not bad then raise exception 'Accès anticipé';end if;
 bad:=false;begin perform public.qa_classes_v3('join',args||jsonb_build_object('lesson',ended));exception when others then bad:=sqlerrm='Salle indisponible ou hors créneau';end;
 if not bad then raise exception 'Accès après créneau';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',pa,'role','authenticated')::text,true);
 if public.qa_classes_v3('join',args)->>'link' is distinct from room then raise exception 'Accès parent adulte incorrect';end if;
 -- Deuxième famille : ni la classe ni le profil de la première ne sont accessibles.
 perform set_config('request.jwt.claims',jsonb_build_object('sub',parent2,'role','authenticated')::text,true);
 if jsonb_array_length(public.qa_classes_v3()->'groups')<>0 then raise exception 'Fuite entre familles';end if;
 bad:=false;begin perform public.qa_classes_v3('list',jsonb_build_object('profile',pr));exception when others then bad:=sqlerrm='Profil élève requis';end;
 if not bad then raise exception 'Usurpation du profil';end if;
 bad:=false;begin perform public.qa_classes_v3('join',args);exception when others then bad:=sqlerrm='Inscription requise';end;
 if not bad then raise exception 'Direct hors classe';end if;
 -- Âge inconnu et mineur : refus serveur, même pendant le créneau.
 reset role;update public.learner_profiles set birth_date=null where id=l;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',e,'role','authenticated')::text,true);
 bad:=false;begin perform public.qa_classes_v3('join',args);exception when others then bad:=sqlerrm like 'Accès direct réservé%';end;
 if not bad then raise exception 'Âge inconnu accepté';end if;
 reset role;update public.learner_profiles set birth_date=current_date-interval '12 years' where id=l;
 set local role authenticated;
 bad:=false;begin perform public.qa_classes_v3('join',args);exception when others then bad:=sqlerrm like 'Accès direct réservé%';end;
 if not bad then raise exception 'Mineur accepté';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',a,'role','authenticated')::text,true);
 bad:=false;begin perform public.qa_classes_v3('join',args);exception when others then bad:=sqlerrm='Profil élève requis';end;
 if not bad then raise exception 'Assistant accepté';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',t,'role','authenticated')::text,true);
 perform public.qa_classes_v3('cancel',args);
 -- Le statut annulé interdit aussi le professeur.
 bad:=false;begin perform public.qa_classes_v3('join',args);exception when others then bad:=sqlerrm='Salle indisponible ou hors créneau';end;
 if not bad then raise exception 'Séance annulée accessible';end if;
 if has_function_privilege('anon','public.qa_classes_v3(text,jsonb)','execute') then raise exception 'RPC anonyme';end if;
end$$;
rollback;
select 'PASS L242: rattachement, validation inter-classe, deux familles, créneau, âge, statuts et refus' as result;
