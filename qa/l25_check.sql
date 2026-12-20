-- Vérification ciblée de Majliss. Toute modification est annulée.
begin;
do $$
declare org uuid; demo uuid; realrec uuid; village uuid; pathname text; e uuid; pa uuid; pr uuid; other_user uuid; bad boolean;
begin
 select c.organization_id into strict org from private.qa24_groups q join public.cohorts c on c.id=q.id where q.pilot;
 select r.id into strict demo from public.majliss_recordings r where r.organization_id=org and r.slug='qa-majliss-audio-1';
 select r.id,r.village_id,r.storage_path into realrec,village,pathname from public.majliss_recordings r join public.majliss_villages v on v.id=r.village_id where r.organization_id=org and v.slug='touba-guinee' order by r.order_index limit 1;
 if realrec is null then raise exception 'Touba QA absent';end if;
 select lp.user_id,lp.guardian_user_id,lp.profile_id into strict e,pa,pr from public.learner_profiles lp join public.learner_cohort_memberships lm on lm.learner_id=lp.id join private.qa24_groups q on q.id=lm.cohort_id where q.pilot and lm.status='active';
 select m.user_id into strict other_user from public.organization_memberships m where m.organization_id=org and m.role='learner' and m.status='active' and m.user_id<>e;
 set local role anon;
 if not exists(select from public.majliss_recordings where id=demo) or not exists(select from public.majliss_recordings where id=realrec) or not exists(select from storage.objects where bucket_id='majliss-ingestion' and name=pathname) then raise exception 'Audio gratuit absent';end if;
 if has_table_privilege('anon','public.profile_media_favorites','select') then raise exception 'Favoris exposés';end if;
 reset role;
 update public.majliss_villages set status='draft',published_at=null where id=village;
 set local role anon;
 if exists(select from public.majliss_recordings where id=realrec) or exists(select from storage.objects where bucket_id='majliss-ingestion' and name=pathname) then raise exception 'Brouillon accessible';end if;
 reset role;
 update public.majliss_villages set status='published',published_at=now() where id=village;
 update public.majliss_recordings set access_tier='premium' where id=realrec;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',e,'role','authenticated')::text,true);
 if exists(select from public.majliss_recordings where id=realrec) or exists(select from storage.objects where bucket_id='majliss-ingestion' and name=pathname) then raise exception 'Premium exposé';end if;
 bad:=false;
 begin insert into public.profile_media_favorites(organization_id,profile_id,recording_id) values(org,pr,realrec);
 exception when insufficient_privilege then bad:=true;end;
 if not bad then raise exception 'Favori Premium non autorisé';end if;
 reset role;
 update public.majliss_recordings set access_tier='free',status='archived' where id=realrec;
 set local role anon;
 if exists(select from public.majliss_recordings where id=realrec) or exists(select from storage.objects where bucket_id='majliss-ingestion' and name=pathname) then raise exception 'Contenu retiré accessible';end if;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',e,'role','authenticated')::text,true);
 insert into public.profile_media_progress(organization_id,profile_id,recording_id,actor_user_id,position_seconds,duration_seconds)
 values(org,pr,demo,e,3,8) on conflict(profile_id,recording_id) do update set actor_user_id=e,position_seconds=3,duration_seconds=8,completed_at=null;
 insert into public.profile_media_favorites(organization_id,profile_id,recording_id) values(org,pr,demo) on conflict do nothing;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',pa,'role','authenticated')::text,true);
 if not exists(select from public.profile_media_progress where profile_id=pr and recording_id=demo and position_seconds=3) or not exists(select from public.profile_media_favorites where profile_id=pr and recording_id=demo) then raise exception 'Suivi parent absent';end if;
 insert into public.profile_media_progress(organization_id,profile_id,recording_id,actor_user_id,position_seconds,duration_seconds)
 values(org,pr,demo,pa,5,8) on conflict(profile_id,recording_id) do update set actor_user_id=pa,position_seconds=5;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',e,'role','authenticated')::text,true);
 if not exists(select from public.profile_media_progress where profile_id=pr and recording_id=demo and position_seconds=5 and actor_user_id=pa) then raise exception 'Reprise élève incorrecte';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',other_user,'role','authenticated')::text,true);
 if exists(select from public.profile_media_progress where profile_id=pr) or exists(select from public.profile_media_favorites where profile_id=pr) then raise exception 'Fuite inter-profils';end if;
 bad:=false;begin insert into public.profile_media_favorites(organization_id,profile_id,recording_id) values(org,pr,demo);
 exception when insufficient_privilege then bad:=true;end;
 if not bad then raise exception 'Favori hors profil accepté';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',pa,'role','authenticated')::text,true);
 delete from public.profile_media_favorites where profile_id=pr and recording_id=demo;
 if found is false then raise exception 'Retrait favori impossible';end if;
end$$;
rollback;
select 'PASS L25: gratuit, brouillon, Premium, retrait, favoris et reprise élève-parent, isolation' as result;
