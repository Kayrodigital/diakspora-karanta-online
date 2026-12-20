-- Read-only preflight for production. No mutation, no auth identities returned.
-- Run on Karanta production (tcbxscwgorxixlwyiico), not Karanta QA.
with expected_rpc(name) as (
  values ('qa_study_v3'), ('qa_team_v3'), ('qa_classes_v3'), ('qa26_catalog'),
         ('qa26_submit'), ('qa26_review_list'), ('qa26_review_answer'),
         ('qa27_center'), ('qa28_admin'), ('qa282_beta'), ('qa29_feedback')
), missing_rpc as (
  select name from expected_rpc e where not exists(
    select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace
    where n.nspname='public' and p.proname=e.name
  )
), expected_courses(title,minimum_videos) as (
  values ('Mukhtasar Al-Akhdari',57), ('Nahou Al-Wadih',5), ('Hidayat al-Mustafid fi Ahkam at-Tajwid',5)
), catalogue as (
  select e.title,e.minimum_videos,
    (select count(distinct r.external_url) from public.books b
      join public.chapters c on c.book_id=b.id
      join public.lessons l on l.chapter_id=c.id
      join public.sessions s on s.lesson_id=l.id
      join public.lesson_resources r on r.session_id=s.id
     where b.organization_id='390a6abd-8712-490c-8f8d-846165bf9f9f'
       and b.title=e.title and b.status='published' and c.status='published'
       and l.status='published' and s.status='published'
       and r.status='active' and r.resource_type='youtube'
       and r.distribution_authorized is true and r.access_tier='free'
    ) as available
  from expected_courses e
), production_org as (
  select exists(select 1 from public.organizations
    where id='390a6abd-8712-490c-8f8d-846165bf9f9f') as present,
  exists(select 1 from public.organizations
    where id='889bf42c-6b84-480b-9cda-8a5b47046eee') as qa_org_present
)
select jsonb_build_object(
 'production_org',p.present,
 'qa_org_present',p.qa_org_present,
 'missing_rpc',coalesce((select jsonb_agg(name order by name) from missing_rpc),'[]'),
 'catalogue',(select jsonb_agg(to_jsonb(c) order by title) from catalogue c),
 'existing_data',jsonb_build_object(
   'accounts',(select count(*) from auth.users),
   'progress',(select count(*) from public.profile_session_progress),
   'notes',(select count(*) from public.lesson_notes)
 ),
 'database_baseline_ready',p.present and not p.qa_org_present
   and not exists(select from missing_rpc)
   and not exists(select from catalogue where available<minimum_videos),
 'warning','This baseline is necessary but does not establish RLS correctness, tested restoration, or end-to-end authentication.'
) as readiness from production_org p;
