-- Production candidate only. Keep the existing RPC, grants and class-level authorization.
do $migration$
declare
  body text;
begin
  if current_setting('karanta.release_stage',true) is distinct from 'public_release_confirmed' then raise exception 'Cible de migration non confirmée'; end if;
  select pg_get_functiondef(oid) into strict body from pg_proc
  where oid='private.kv3_rpc_qa_classes_v3(text,jsonb)'::regprocedure
    and md5(prosrc)='c876ebb3034c141f301696c04e1eaa80'
    and exists(select from public.organizations where id='390a6abd-8712-490c-8f8d-846165bf9f9f');
  body := replace(body, $a$g uuid:=(p->>'group')::uuid$a$, $b$g uuid:=nullif(p->>'group','')::uuid$b$);
  -- Dater le report et l'annulation : la file d'e-mails regroupe une série par date de changement. Sans cela, un second changement isolé n'est pas annoncé.
  if position($a$set status='cancelled',change_reason='Annulation du cours'$a$ in body)=0 or position($a$status='rescheduled',join_url=null,change_reason='Modification du planning'$a$ in body)=0 then raise exception 'Unexpected planning rule'; end if;
  body := replace(body,$a$status='rescheduled',join_url=null,change_reason='Modification du planning'$a$,$b$status='rescheduled',updated_at=now(),join_url=null,change_reason='Modification du planning'$b$);
  body := replace(body,$a$set status='cancelled',change_reason='Annulation du cours'$a$,$b$set status='cancelled',updated_at=now(),change_reason='Annulation du cours'$b$);
  -- Production : les cours du professeur ont la portée « cohort ». Sans cela, aucune classe ne peut être créée.
  -- private.can_teach_course reste exigé : seuls les cours déjà enseignés par le professeur sont admis, jamais « invite ».
  if (length(body)-length(replace(body,$a$c.access_scope='organization' and private.can_teach_course(c.id)$a$,'')))/length($a$c.access_scope='organization' and private.can_teach_course(c.id)$a$)<>3 then raise exception 'Unexpected course rule'; end if;
  body := replace(body,$a$c.access_scope='organization' and private.can_teach_course(c.id)$a$,$b$c.access_scope in ('organization','cohort') and private.can_teach_course(c.id)$b$);
  body := replace(body, $a$'task',x.task,$a$, $b$'task',x.task,'series',s.recurrence_group_id,'zone',s.timezone,$b$);
  body := replace(body,$a$make_interval(mins=>minutes),'Europe/Paris','scheduled'$a$,$b$make_interval(mins=>minutes),coalesce((select name from pg_catalog.pg_timezone_names where name=p->>'zone'),'Europe/Paris'),'scheduled'$b$);
  body := replace(body, $a$if op='join' then$a$, $b$
 -- This point is after authorization and the active class row lock.
 if op in ('plan','stop_series','edit_series') then
   if not staff or not private.kv3_24_teacher(g) then raise exception 'Action réservée au professeur de la classe'; end if;
   declare
     series_id uuid;
     item record;
     v_start timestamptz;
     base_time timestamp;
     first_time timestamptz;
     zone_name text:=coalesce(p->>'zone','Europe/Paris');
     n int:=coalesce((p->>'count')::int,1);
     cnt int:=0;
     ref uuid;
     first_id uuid;
   begin
     perform pg_advisory_xact_lock(hashtext(actor::text));
     if op <> 'stop_series' then
       if not exists(select from pg_catalog.pg_timezone_names where name=zone_name) then raise exception 'Créneau invalide : fuseau horaire inconnu'; end if;
       if dt is null or dt < now()-interval '2 minutes' or minutes is null or minutes not between 10 and 240 then raise exception 'Créneau invalide : vérifiez la date et la durée'; end if;
       if link is null or link !~ '^https://(meet[.]google[.]com|([a-z0-9-]+[.])?zoom[.]us)/[^[:space:]]+$' then raise exception 'Lien Zoom ou Meet requis';end if;
       base_time:=dt at time zone zone_name;
     end if;
     if op='plan' then
       if n not between 1 and 52 or title is null or length(title) not between 2 and 180 then raise exception 'Cours invalide : vérifiez le titre et les dates';end if;
       if n>1 then series_id:=gen_random_uuid();end if;
       for i in 0..n-1 loop
         v_start:=(base_time+make_interval(weeks=>i)) at time zone zone_name;
         if v_start at time zone zone_name <> base_time+make_interval(weeks=>i) then raise exception 'Créneau inexistant lors du changement d’heure';end if;
         ref:=(public.qa_classes_v3('schedule',jsonb_build_object('group',g,'zone',zone_name,'start',v_start,'minutes',minutes,'task',p->>'task','title',title,'link',link))->>'id')::uuid;
         update public.live_sessions set timezone=zone_name,recurrence_group_id=series_id,
          recurrence_rule=case when n>1 then 'FREQ=WEEKLY;COUNT='||n end
          where id=ref and cohort_id=g and host_user_id=actor;
         first_id:=coalesce(first_id,ref);
       end loop;
       return jsonb_build_object('id',first_id,'series',series_id,'count',n);
     end if;
     select s.recurrence_group_id,s.starts_at into series_id,first_time
     from public.live_sessions s join private.kv3_24_lessons x on x.id=s.id
     where s.id=sid and s.organization_id=org and s.cohort_id=g and s.host_user_id=actor
       and s.starts_at>now() and s.status in ('scheduled','rescheduled');
     if series_id is null then raise exception 'Cours introuvable ou déjà commencé'; end if;
     for item in select s.id,s.starts_at from public.live_sessions s join private.kv3_24_lessons x on x.id=s.id
       where s.cohort_id=g and s.organization_id=org and s.host_user_id=actor and s.recurrence_group_id=series_id
       and s.starts_at>=first_time and s.status in ('scheduled','rescheduled') order by s.starts_at for update of s loop
       if op='stop_series' then
         perform public.qa_classes_v3('cancel',jsonb_build_object('group',g,'lesson',item.id));
       else
         v_start:=(base_time+((item.starts_at at time zone zone_name)-(first_time at time zone zone_name))) at time zone zone_name;
         if v_start at time zone zone_name <> base_time+((item.starts_at at time zone zone_name)-(first_time at time zone zone_name)) then raise exception 'Créneau inexistant lors du changement d’heure';end if;
         perform public.qa_classes_v3('reschedule',jsonb_build_object('group',g,'lesson',item.id,'start',v_start,'minutes',minutes,'link',link));
         update public.live_sessions set timezone=zone_name where id=item.id and timezone<>zone_name;
       end if;
       cnt:=cnt+1;
     end loop;
     return jsonb_build_object('count',cnt,'series',series_id);
   end;
 end if;
 if op='join' then$b$);
 if position('stop_series' in body)=0 or position('nullif(p->>''group''' in body)=0 or position('s.recurrence_group_id,''zone''' in body)=0 then
    raise exception 'Unexpected production RPC'; end if;
 execute body;
end
$migration$;
notify pgrst,'reload schema';
