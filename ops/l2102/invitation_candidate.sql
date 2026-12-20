-- L2.10.2 candidate only; confirmed adult-email invitation flow.
-- Do not seed accounts or send invitations from this migration.
create table private.kv3_invites(
 id uuid primary key references public.organization_invitations(id) on delete cascade,
 address text not null
);
create table private.kv3_invite_log(
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade,
 actor uuid not null, action text not null, target uuid not null, label text not null, at timestamptz not null default now()
);
alter table private.kv3_invites enable row level security;
alter table private.kv3_invite_log enable row level security;
revoke all on private.kv3_invites,private.kv3_invite_log from public,anon,authenticated;
CREATE OR REPLACE FUNCTION private.kv3_beta(op text, p jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare org constant uuid:='390a6abd-8712-490c-8f8d-846165bf9f9f'; a uuid:=auth.uid(); addr text:=lower(btrim(p->>'email')); fullname text:=btrim(p->>'name'); inv public.organization_invitations; pid uuid;
begin
 if a is null then raise exception 'Connexion requise' using errcode='42501';end if;
 if op='accept' then
 select lower(email) into addr from auth.users where id=a and email_confirmed_at is not null;
 if addr is null then return 'false'; end if;
 perform pg_advisory_xact_lock(hashtext(org::text),hashtext(addr));
 select i.* into inv from public.organization_invitations i join private.kv3_invites b on b.id=i.id and b.address=addr
 where i.organization_id=org and lower(i.email)=addr and i.status='invited' and i.role='learner' and i.user_id is null and i.expires_at>now() for update of i;
 if not found then return 'false';end if;
 select id into strict pid from public.profiles where auth_user_id=a and status='active' and (organization_id is null or organization_id=org) for update;
 if exists(select from public.organization_memberships where user_id=a and organization_id=org) then return 'false';end if;
 update public.profiles set organization_id=org,profile_type='learner',full_name=inv.full_name where id=pid;
 insert into public.organization_memberships(organization_id,user_id,role,status,invited_by) values(org,a,'learner','active',inv.invited_by);
 insert into public.learner_profiles(organization_id,user_id,profile_id,full_name,status) values(org,a,pid,inv.full_name,'active');
 update public.organization_invitations set user_id=a,status='accepted',accepted_at=now(),updated_at=now() where id=inv.id;
 else
 if not exists(select from public.organization_memberships m join public.profiles pr on pr.auth_user_id=m.user_id and pr.organization_id=m.organization_id and pr.status='active' where m.user_id=a and m.organization_id=org and m.role in ('owner','admin') and m.status='active') then raise exception 'Administration requise' using errcode='42501';end if;
 if op='list' then
 return coalesce((select jsonb_agg(jsonb_build_object('id',i.id,'email',i.email,'name',i.full_name,'expires',i.expires_at) order by i.created_at desc) from public.organization_invitations i join private.kv3_invites b on b.id=i.id where i.organization_id=org and i.status='invited' and i.expires_at>now()),'[]');
 elsif op='create' then
 if coalesce(length(fullname),0) not between 2 and 120 or coalesce(addr,'') !~ '^[^[:space:]@]+@[^[:space:]@]+[.][^[:space:]@]+$' or length(addr)>254 or p->>'adult' is distinct from 'true' then raise exception 'Vérifiez les coordonnées et la majorité';end if;
 perform pg_advisory_xact_lock(hashtext(org::text),hashtext(addr));
 if exists(select from public.profiles pr where pr.organization_id=org and lower(pr.email)=addr) then raise exception 'Compte déjà présent';end if;
 update public.organization_invitations i set status='expired',updated_at=now() where i.organization_id=org and lower(i.email)=addr and i.status='invited' and i.expires_at<=now() and exists(select from private.kv3_invites b where b.id=i.id);
 insert into public.organization_invitations(organization_id,email,full_name,role,invited_by,expires_at) values(org,addr,fullname,'learner',a,now()+interval '7 days') returning * into inv;
 insert into private.kv3_invites values(inv.id,addr);
 elsif op='cancel' then
 update public.organization_invitations i set status='revoked',updated_at=now() where i.id=(p->>'id')::uuid and i.status='invited' and i.organization_id=org and exists(select from private.kv3_invites b where b.id=i.id) returning * into strict inv;
 else raise exception 'Action invalide';end if;
 end if;
 insert into private.kv3_invite_log(organization_id,actor,action,target,label) values(org,a,case op when 'create' then 'Invitation créée' when 'accept' then 'Invitation acceptée' else 'Invitation retirée' end,inv.id,inv.full_name);
 return 'true';
end$function$;
revoke all on function private.kv3_beta(text,jsonb) from public,anon,authenticated;
grant execute on function private.kv3_beta(text,jsonb) to authenticated;
create or replace function public.qa282_beta(op text,p jsonb default '{}') returns jsonb language sql security invoker set search_path='' as $$select private.kv3_beta(op,p)$$;
revoke all on function public.qa282_beta(text,jsonb) from public,anon,authenticated;
grant execute on function public.qa282_beta(text,jsonb) to authenticated;
