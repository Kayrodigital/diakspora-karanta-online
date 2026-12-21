begin;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='teacher.f1c314@example.test'),true);
set local role authenticated;
do $$
declare
  c jsonb;
  s jsonb;
  info jsonb;
  params jsonb;
  runs jsonb;
  d timestamptz:=((date_trunc('week',localtimestamp)+interval '9 days 18 hours') at time zone 'Europe/Paris');
begin
 c:=public.qa_classes_v3('create',jsonb_build_object('group','','title','hhhhh','course',public.qa_classes_v3()#>>'{courses,0,id}'));
 params:=jsonb_build_object('group',c->>'id','title','Cours du mercredi','start',d,'count',24,'zone','Europe/Paris','minutes',60,'link','https://meet.google.com/abc-defg-hij');
 s:=public.qa_classes_v3('plan',params);
 select x->'lessons' into runs from jsonb_array_elements(public.qa_classes_v3()->'groups') x where x->>'id'=c->>'id';
 if jsonb_array_length(runs) is distinct from 24 or exists(select from jsonb_array_elements(runs) x where x->>'series' is distinct from s->>'series' or to_char((x->>'start')::timestamptz at time zone 'Europe/Paris','ID HH24:MI')<>'3 18:00') then raise exception 'weekly failed';end if;
 begin
   perform public.qa_classes_v3('plan',params);
   raise exception 'duplicate accepted';
 exception when others then if sqlerrm='duplicate accepted' then raise;end if;end;
 params:=params||jsonb_build_object('lesson',s->>'id','start',d+interval '1 hour','link','https://zoom.us/j/123456789');
 info:=public.qa_classes_v3('edit_series',params);
 if info->>'count' is distinct from '24' then raise exception 'edit failed';end if;
 info:=public.qa_classes_v3('stop_series',params);
 if info->>'count' is distinct from '24' then raise exception 'cancel failed';end if;
 perform set_config('karanta.test',params::text,true);
end$$;
reset role;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='eleve.a363e1@example.test'),true);
set local role authenticated;
do $$begin
 begin
 perform public.qa_classes_v3('plan',current_setting('karanta.test')::jsonb);
 raise exception 'learner accepted';
 exception when others then if sqlerrm='learner accepted' then raise;end if;end;
end$$;
select 'create, 24 weeks, DST, conflict, edit, stop, access' as pass;
rollback;
