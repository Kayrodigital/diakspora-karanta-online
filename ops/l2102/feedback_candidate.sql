-- L2.10.2 candidate only; no pilot dependency or copied feedback.
create table private.kv3_feedback(
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade,
 actor uuid not null, created_at timestamptz not null default now(),
 category text not null check(category in ('connexion','cours','progression','classe','majliss','navigation','autre')),
 rating integer not null check(rating between 1 and 5),
 message text not null check(char_length(message) between 10 and 1200),
 state text not null default 'new' check(state in ('new','reviewed','resolved'))
);
create index kv3_feedback_quota_idx on private.kv3_feedback(organization_id,actor,created_at);
alter table private.kv3_feedback enable row level security;
revoke all on private.kv3_feedback from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_feedback(op text, p jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare a uuid:=auth.uid(); org constant uuid:='390a6abd-8712-490c-8f8d-846165bf9f9f'; admin boolean; k text:=p->>'category'; m text:=btrim(p->>'message'); v integer; target uuid;
begin
 if a is null or not exists(select from public.organization_memberships where user_id=a and organization_id=org and status='active') or not exists(select from public.profiles where auth_user_id=a and organization_id=org and status='active') then raise exception 'Accès refusé' using errcode='42501';end if;
 select exists(select from public.organization_memberships where user_id=a and organization_id=org and status='active' and role in ('admin','owner')) into admin;
 if op='submit' then
   perform pg_advisory_xact_lock(hashtext('qa29-feedback'),hashtext(a::text));
   if (select count(*) from private.kv3_feedback where organization_id=org and actor=a and created_at>now()-interval '1 day')>=5 then raise exception 'Limite de cinq retours par jour';end if;
   if coalesce(k,'') not in ('connexion','cours','progression','classe','majliss','navigation','autre') or coalesce(char_length(m),0) not between 10 and 1200 or coalesce(p->>'rating','') !~ '^[1-5]$' then raise exception 'Retour invalide';end if;
   v:=(p->>'rating')::integer;
   insert into private.kv3_feedback(organization_id,actor,category,rating,message) values(org,a,k,v,m);
   return 'true';
 elsif op='list' and admin then
   return jsonb_build_object('pending',(select count(*) from public.organization_invitations i where i.status='invited' and i.expires_at>now() and i.organization_id=org),'accepted',(select count(*) from public.organization_invitations i where i.status='accepted' and i.organization_id=org),'feedback',coalesce((select jsonb_agg(to_jsonb(f)) from (select id,created_at,category,rating,message,state from private.kv3_feedback where organization_id=org order by (state='new') desc,created_at desc limit 200) f),'[]'::jsonb));
 elsif op='state' and admin then
   if coalesce(p->>'state','') not in ('new','reviewed','resolved') then raise exception 'Statut invalide';end if;
   update private.kv3_feedback set state=p->>'state' where organization_id=org and id=(p->>'id')::uuid returning id into strict target;
   return 'true';
 end if;
 raise exception 'Accès refusé' using errcode='42501';
end$function$;
revoke all on function private.kv3_feedback(text,jsonb) from public,anon,authenticated;
grant execute on function private.kv3_feedback(text,jsonb) to authenticated;
create or replace function public.qa29_feedback(op text,p jsonb default '{}') returns jsonb language sql security invoker set search_path='' as $$select private.kv3_feedback(op,p)$$;
revoke all on function public.qa29_feedback(text,jsonb) from public,anon,authenticated;
grant execute on function public.qa29_feedback(text,jsonb) to authenticated;
