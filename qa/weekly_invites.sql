begin;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='teacher.f1c314@example.test'),true);
set local role authenticated;
do $$
declare
 g text;
 a jsonb;
 p jsonb;
begin
 select x->>'id' into strict g from jsonb_array_elements(public.qa_classes_v3()->'groups') x where x->>'pilot'='true';
 p:=jsonb_build_object('group',g,'start',date_trunc('hour',now()+interval '33 days 6 hours'),'minutes',60,'title','Essai hebdomadaire','link','https://zoom.us/j/123456789','count',12,'zone','Europe/Paris');
 a:=public.qa_classes_v3('plan',p);
 perform set_config('karanta.serie',a->>'series',true);
 perform set_config('karanta.cap',p::text,true);
end$$;
reset role;
do $$
declare
 seq uuid:=current_setting('karanta.serie')::uuid;
 n int; addresses int; links int; repeat_count int;
begin
 select count(*),count(distinct recipient_email),count(*) filter(where join_url='/v3/classe#direct='||seq::text)
 into n,addresses,links from public.claim_due_live_email_notifications(100) d where kind='invitation'
 and exists(select from public.live_sessions s where s.id=d.live_session_id and s.recurrence_group_id=seq);
 if n=0 or n<>addresses or n<>links then raise exception 'Unexpected deliveries % % %',n,addresses,links; end if;
 select count(*) into repeat_count from public.claim_due_live_email_notifications(100);
 if repeat_count<>0 then raise exception 'Duplicate';end if;
 perform set_config('karanta.invites',n::text,true);
end$$;
select current_setting('karanta.invites') invitations, 'no duplicates, no external room' checks;
rollback;
