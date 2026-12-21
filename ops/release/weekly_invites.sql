-- Only install against the inspected production version of the service-only dispatcher.
do $$begin
 if current_setting('karanta.release_stage',true) is distinct from 'public_release_confirmed' or not exists(select from public.organizations where id='390a6abd-8712-490c-8f8d-846165bf9f9f') or
 not exists(select from pg_proc where oid='public.claim_due_live_email_notifications(int)'::regprocedure and md5(prosrc)='4f7e3218100aa8b761600f106f59c0d9') then raise exception 'Unexpected environment or revision'; end if;
end$$;
CREATE OR REPLACE FUNCTION public.claim_due_live_email_notifications(p_limit integer DEFAULT 50)
 RETURNS TABLE(delivery_id uuid, organization_id uuid, live_session_id uuid, recipient_email text, recipient_name text, kind text, title text, description text, provider text, join_url text, replay_url text, starts_at timestamp with time zone, ends_at timestamp with time zone, timezone text, course_title text, cohort_name text, organization_name text, attempt integer)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 update public.live_session_email_deliveries d set status='skipped',updated_at=now()
 from public.live_sessions s where s.id=d.live_session_id and d.status in ('queued','failed')
 and (s.notification_revision<>d.revision or (s.starts_at<=now() and d.kind not in ('cancelled','replay')));
 update public.live_session_email_deliveries
 set status='failed', next_attempt_at=now(), last_error='Envoi interrompu avant confirmation.', updated_at=now()
 where status='sending' and updated_at < now() - interval '15 minutes';

 with candidates as (
  select s.*,e.kind,e.scheduled_for from public.live_sessions s
  cross join lateral (
   select 'invitation'::text kind,s.created_at scheduled_for where s.notification_revision=1 and s.status in ('scheduled','rescheduled','live') and s.starts_at>now()
   union all select 'updated',s.updated_at where s.notification_revision>1 and s.status in ('scheduled','rescheduled','live') and s.starts_at>now()
   union all select 'cancelled',s.updated_at where s.status='cancelled'
   union all select 'reminder_24h',s.starts_at-interval '24 hours' where s.status in ('scheduled','rescheduled') and s.starts_at>now() and s.starts_at-interval '24 hours'>=s.updated_at and s.starts_at>now()+interval '1 hour'
   union all select 'reminder_1h',s.starts_at-interval '1 hour' where s.status in ('scheduled','rescheduled') and s.starts_at>now() and s.starts_at-interval '1 hour'>=s.updated_at
   union all select 'replay',s.updated_at where s.status='completed' and nullif(btrim(s.replay_url),'') is not null
  ) e where e.scheduled_for<=now()
 ), session_events as (
  -- A single announcement for a batch. Reminders belong to each lesson.
  select a.* from candidates a where a.recurrence_group_id is null or a.kind not in ('invitation','updated','cancelled') or not exists(
    select 1 from candidates b where b.recurrence_group_id=a.recurrence_group_id and b.cohort_id=a.cohort_id
     and a.kind=b.kind and a.scheduled_for=b.scheduled_for and (b.starts_at,b.id)<(a.starts_at,a.id))
 ), learner_access as (
  select distinct se.id live_session_id,lp.user_id,coalesce(p.email,lp.email) email,coalesce(p.preferred_name,p.full_name,lp.preferred_name,lp.full_name) name
  from session_events se join public.learner_cohort_memberships lcm on lcm.organization_id=se.organization_id and lcm.status='active'
   and (lcm.cohort_id=se.cohort_id or (se.cohort_id is null and se.course_id is not null and exists (
    select 1 from public.course_cohorts cc where cc.organization_id=se.organization_id and cc.course_id=se.course_id and cc.cohort_id=lcm.cohort_id)))
  join public.learner_profiles lp on lp.id=lcm.learner_id and lp.organization_id=se.organization_id and lp.status='active'
  left join public.profiles p on p.id=lp.user_id
  union
  select distinct se.id,ce.user_id,p.email,coalesce(p.preferred_name,p.full_name)
  from session_events se join public.course_enrollments ce on ce.organization_id=se.organization_id and ce.course_id=se.course_id and ce.status in ('active','completed')
  join public.profiles p on p.id=ce.user_id where se.cohort_id is null and se.course_id is not null
  union
  select distinct se.id,om.user_id,p.email,coalesce(p.preferred_name,p.full_name)
  from session_events se join public.organization_memberships om on om.organization_id=se.organization_id and om.status='active' and om.role in ('learner','parent')
  join public.profiles p on p.id=om.user_id where se.cohort_id is null and se.course_id is null
 ), guardians as (
  select distinct se.id live_session_id,lp.guardian_user_id user_id,gp.email,coalesce(gp.preferred_name,gp.full_name) name
  from session_events se join public.learner_cohort_memberships lcm on lcm.organization_id=se.organization_id and lcm.status='active'
   and (lcm.cohort_id=se.cohort_id or (se.cohort_id is null and se.course_id is not null and exists (
    select 1 from public.course_cohorts cc where cc.organization_id=se.organization_id and cc.course_id=se.course_id and cc.cohort_id=lcm.cohort_id)))
  join public.learner_profiles lp on lp.id=lcm.learner_id and lp.organization_id=se.organization_id and lp.status='active' and lp.guardian_user_id is not null
  join public.profiles gp on gp.id=lp.guardian_user_id
 ), recipients as (select * from learner_access union select * from guardians)
 insert into public.live_session_email_deliveries (organization_id,live_session_id,recipient_user_id,recipient_email,recipient_name,kind,revision,scheduled_for)
 select distinct se.organization_id,se.id,r.user_id,lower(btrim(r.email)),r.name,se.kind,se.notification_revision,se.scheduled_for
 from session_events se join recipients r on r.live_session_id=se.id
 where nullif(btrim(r.email),'') is not null
 and not (se.kind='invitation' and se.recurrence_group_id is not null and exists(
   select 1 from public.live_session_email_deliveries old join public.live_sessions other on other.id=old.live_session_id
   where other.recurrence_group_id=se.recurrence_group_id and other.cohort_id=se.cohort_id
     and old.recipient_email=lower(btrim(r.email)) and old.kind='invitation' and old.status<>'skipped'))
 -- Un changement de série s'annonce une fois : sans cela, l'avis repart pour la séance suivante après chaque cours.
 and not (se.kind='updated' and se.recurrence_group_id is not null and exists(
   select 1 from public.live_session_email_deliveries old join public.live_sessions other on other.id=old.live_session_id
   where other.recurrence_group_id=se.recurrence_group_id and other.cohort_id=se.cohort_id and old.scheduled_for=se.scheduled_for
     and old.recipient_email=lower(btrim(r.email)) and old.kind='updated' and old.status<>'skipped'))
 and not (
  se.kind in ('reminder_24h','reminder_1h','cancelled') and exists (
   select 1 from public.live_session_email_deliveries previous where previous.live_session_id=se.id
    and previous.recipient_email=lower(btrim(r.email)) and previous.kind=se.kind and previous.revision=se.notification_revision and previous.status in ('queued','sending','sent')))
 on conflict on constraint live_session_email_deliveries_live_session_id_recipient_ema_key do nothing;

 return query
 with due as (
  select d.id from public.live_session_email_deliveries d where d.status in ('queued','failed')
   and d.scheduled_for<=now() and coalesce(d.next_attempt_at,d.scheduled_for)<=now() and d.attempts<6
  order by d.scheduled_for,d.created_at for update skip locked
  limit greatest(1,least(coalesce(p_limit,50),100))
 ), claimed as (
  update public.live_session_email_deliveries d set status='sending',attempts=d.attempts+1,updated_at=now(),last_error=null
  from due where d.id=due.id returning d.*
 )
 select c.id,c.organization_id,c.live_session_id,c.recipient_email,c.recipient_name,c.kind,
  s.title,s.description,s.provider,
  case when exists(select from private.kv3_24_lessons x where x.id=s.id)
  then '/v3/classe#direct='||coalesce(s.recurrence_group_id,s.id)::text else s.join_url end,s.replay_url,s.starts_at,s.ends_at,s.timezone,
  crs.title,coh.name,org.name,c.attempts
 from claimed c join public.live_sessions s on s.id=c.live_session_id
 join public.organizations org on org.id=c.organization_id
 left join public.courses crs on crs.id=s.course_id
 left join public.cohorts coh on coh.id=s.cohort_id;
end; $function$;
revoke execute on function public.claim_due_live_email_notifications(int) from public,anon,authenticated;
grant execute on function public.claim_due_live_email_notifications(int) to service_role;
