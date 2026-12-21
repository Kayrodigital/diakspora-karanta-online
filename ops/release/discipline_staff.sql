-- Apply only to the inspected production candidate. Existing roles and catalog structure unchanged.
do $migration$
declare body text;
begin
 if current_setting('karanta.release_stage',true) is distinct from 'public_release_confirmed' then raise exception 'Cible de migration non confirmée'; end if;
 select pg_get_functiondef(oid) into strict body from pg_proc where oid='private.kv3_28_admin(text,jsonb)'::regprocedure
 and md5(prosrc)='80344f51c7e16297675b58b8a89db0fd'
 and exists(select from public.organizations where id='390a6abd-8712-490c-8f8d-846165bf9f9f');
 body:=replace(body,$old$ if not manager and not(teacher and op in('queue','approve','reject')) then raise exception 'Accès refusé' using errcode='42501';end if;$old$,$new$ if not manager and not(teacher and op in('queue','approve','reject')) and not coalesce(op='subject' and target_id is null and (private.kv3_23_member()).kind in ('teacher','assistant'),false) then raise exception 'Accès refusé' using errcode='42501';end if;$new$);
 body:=replace(body,$old$ if op='subject' then
 if target_id is null then$old$,$new$ if op='subject' then
 title:=btrim(regexp_replace(title,'[[:space:]]+',' ','g'));
 if coalesce(length(title),0) not between 2 and 120 then raise exception 'Discipline : saisissez un nom de 2 à 120 caractères';end if;
 perform pg_advisory_xact_lock(hashtext('karanta:subjects:'||org::text));
 if exists(select from public.subjects s where s.organization_id=org and s.id is distinct from target_id and lower(btrim(regexp_replace(s.name,'[[:space:]]+',' ','g')))=lower(title)) then raise exception 'Discipline déjà existante. Choisissez-la dans la liste.';end if;
 if target_id is null then$new$);
 if position('Discipline déjà existante' in body)=0 or position('target_id is null and (private.kv3_23_member()).kind' in body)=0 then raise exception 'Unexpected RPC version';end if;
 execute body;
end
$migration$;
