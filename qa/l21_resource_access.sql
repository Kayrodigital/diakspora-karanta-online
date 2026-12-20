-- QA Karanta uniquement. Hors des migrations automatiques.
do $$ begin
 if not exists (select 1 from public.books where title='Livre QA fictif' and organization_id='889bf42c-6b84-480b-9cda-8a5b47046eee') then raise exception 'QA uniquement'; end if;
end $$;
create table private.qa_resource_grants (
 resource_id uuid references public.lesson_resources(id) on delete cascade not null,
 user_id uuid references auth.users(id) on delete cascade not null,
 starts_at timestamptz not null default now(), ends_at timestamptz not null,
 revoked_at timestamptz, primary key (resource_id,user_id), check(ends_at>starts_at)
);
revoke all on private.qa_resource_grants from public, anon, authenticated;
alter table private.qa_resource_grants enable row level security;

create function private.qa_can_read_resource(resource uuid)
returns boolean language sql stable security definer set search_path='' as $$
 select exists (
 select 1 from public.lesson_resources r
 join public.sessions s on s.id=r.session_id and s.lesson_id=r.lesson_id
 join public.lessons l on l.id=s.lesson_id
 join public.chapters c on c.id=l.chapter_id
 join public.books b on b.id=c.book_id
 join public.subjects d on d.id=b.subject_id
 where r.id=resource and r.organization_id=s.organization_id
 and r.organization_id=l.organization_id and r.organization_id=c.organization_id
 and r.organization_id=b.organization_id and r.organization_id=d.organization_id
 and r.status='active' and r.distribution_authorized is true and r.published_at<=now()
 and s.status='published' and l.status='published' and c.status='published'
 and b.status='published' and d.status='published'
 and s.access_tier in ('free','premium') and r.access_tier in ('free','premium')
 and ((s.access_tier='free' and r.access_tier='free') or (
 r.correction_activity_id is null and private.is_organization_member(r.organization_id)
 and exists(select 1 from private.qa_resource_grants g where g.resource_id=r.id
 and g.user_id=auth.uid() and g.revoked_at is null and now()>=g.starts_at and now()<g.ends_at)
 )));
$$;
revoke all on function private.qa_can_read_resource(uuid) from public;
grant execute on function private.qa_can_read_resource(uuid) to anon,authenticated;
create policy qa_public_resource_guard on public.lesson_resources as restrictive for select to anon
using (private.qa_can_read_resource(id));
create policy qa_member_resource_guard on public.lesson_resources as restrictive for select to authenticated
using (private.can_edit_lesson(lesson_id) or private.qa_can_read_resource(id));
create policy qa_granted_resources on public.lesson_resources for select to authenticated
using (correction_activity_id is null and private.qa_can_read_resource(id) and private.is_organization_member(organization_id));
