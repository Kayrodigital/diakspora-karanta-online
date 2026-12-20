-- L2.5 — QA uniquement. Conserver les contenus réels en brouillon.
do $$begin if not exists(select from private.qa24_groups where pilot) then raise exception 'QA uniquement';end if;end$$;

create function private.qa25_public_recording(rid uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from public.majliss_recordings r
 join public.majliss_villages v on v.id=r.village_id and v.organization_id=r.organization_id
 join public.majliss_teachers t on t.id=r.teacher_id and t.organization_id=r.organization_id
 join public.majliss_teacher_villages tv on tv.village_id=v.id and tv.teacher_id=t.id and tv.organization_id=r.organization_id
 where r.id=rid and r.status='published' and r.published_at<=now() and r.access_tier='free'
 and r.review_status='approved' and r.processing_status in ('ready','needs_normalization')
 and v.status='published' and v.published_at<=now() and t.status='published' and t.published_at<=now());
$$;
revoke all on function private.qa25_public_recording(uuid) from public;
grant execute on function private.qa25_public_recording(uuid) to anon,authenticated;
create policy qa25_recording_public_guard on public.majliss_recordings as restrictive for select to anon using(private.qa25_public_recording(id));
create policy qa25_recording_member_guard on public.majliss_recordings as restrictive for select to authenticated using(
 private.qa25_public_recording(id) or private.can_manage_learning(organization_id) or (upload_source='assistant_upload' and uploaded_by=auth.uid()));

create function private.qa25_storage_visible(pathname text) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from public.majliss_recordings r where r.storage_bucket='majliss-ingestion' and r.storage_path=pathname
 and (private.qa25_public_recording(r.id) or r.uploaded_by=auth.uid() or private.can_manage_learning(r.organization_id)));
$$;
revoke all on function private.qa25_storage_visible(text) from public;
grant execute on function private.qa25_storage_visible(text) to anon,authenticated;
create policy qa25_majliss_storage_guard on storage.objects as restrictive for select to anon,authenticated using(
 bucket_id<>'majliss-ingestion' or owner_id=auth.uid()::text or private.qa25_storage_visible(name));

-- Conserver le suivi canonique et permettre le passage élève/parent pour un même profil.
create or replace function private.guard_profile_media_progress() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if new.actor_user_id is distinct from auth.uid() or not private.can_act_as_profile(new.profile_id) then raise exception 'Profile access denied.' using errcode='42501';end if;
 if not exists(select from public.profiles p where p.id=new.profile_id and p.organization_id=new.organization_id and p.status='active')
 or not exists(select from public.majliss_recordings r where r.id=new.recording_id and r.organization_id=new.organization_id and private.qa25_public_recording(r.id)) then
 raise exception 'Media progress organization or recording is invalid.' using errcode='23514';end if;
 if tg_op='UPDATE' and (new.organization_id is distinct from old.organization_id or new.profile_id is distinct from old.profile_id or new.recording_id is distinct from old.recording_id) then raise exception 'Media progress identity fields are immutable.' using errcode='42501';end if;
 if new.duration_seconds is not null then new.position_seconds:=least(new.duration_seconds,new.position_seconds);end if;
 new.last_played_at:=now();
 return new;
end$$;
alter policy profile_media_progress_update on public.profile_media_progress using(private.can_act_as_profile(profile_id)) with check(actor_user_id=auth.uid() and private.can_act_as_profile(profile_id));

create table public.profile_media_favorites(
 organization_id uuid not null references public.organizations(id) on delete cascade,
 profile_id uuid not null references public.profiles(id) on delete cascade,
 recording_id uuid not null,
 created_at timestamptz not null default now(),
 primary key(profile_id,recording_id),
 foreign key(recording_id,organization_id) references public.majliss_recordings(id,organization_id) on delete cascade
);
alter table public.profile_media_favorites enable row level security;
revoke all on public.profile_media_favorites from anon,authenticated;
grant select,insert,delete on public.profile_media_favorites to authenticated;
create policy qa25_fav_read on public.profile_media_favorites for select to authenticated using(private.can_act_as_profile(profile_id) and exists(select from public.profiles p where p.id=profile_id and p.organization_id=profile_media_favorites.organization_id and p.status='active'));
create policy qa25_fav_insert on public.profile_media_favorites for insert to authenticated with check(
 private.can_act_as_profile(profile_id) and exists(select from public.profiles p where p.id=profile_id and p.organization_id=profile_media_favorites.organization_id and p.status='active')
 and private.qa25_public_recording(recording_id));
create policy qa25_fav_delete on public.profile_media_favorites for delete to authenticated using(private.can_act_as_profile(profile_id));

-- Deux sons originaux, fictifs, sans voix ni enseignement. Le domaine .invalid est
-- un marqueur: le lecteur V3 résout ces deux chemins locaux exclusivement.
do $$
declare org uuid; v uuid; t uuid;
begin
 select c.organization_id into strict org from private.qa24_groups q join public.cohorts c on c.id=q.id where q.pilot;
 insert into public.majliss_villages(organization_id,name,slug,description,status,published_at)
 values(org,'Recette audio · QA','qa-majliss-l25','Collection fictive de contrôle technique. Aucun enseignement réel.','published',now()) returning id into v;
 insert into public.majliss_teachers(organization_id,display_name,slug,biography,status,published_at)
 values(org,'Sons de recette','qa-majliss-sons','Signaux sonores synthétiques pour vérifier le lecteur.','published',now()) returning id into t;
 insert into public.majliss_teacher_villages(organization_id,village_id,teacher_id) values(org,v,t);
 insert into public.majliss_recordings(organization_id,village_id,teacher_id,title,slug,description,media_type,media_url,duration_seconds,order_index,access_tier,status,published_at,review_status,processing_status)
 values(org,v,t,'Test audio 1','qa-majliss-audio-1','Signal sonore de recette, aucun enseignement.','audio','https://karanta.invalid/v3/media/majliss-demo-1.mp3',8,1,'free','published',now(),'approved','ready'),
 (org,v,t,'Test audio 2','qa-majliss-audio-2','Signal sonore de recette, aucun enseignement.','audio','https://karanta.invalid/v3/media/majliss-demo-2.mp3',9,2,'free','published',now(),'approved','ready');
end$$;
