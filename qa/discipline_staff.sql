begin;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='assistant.bc4287@example.test'),true);
set local role authenticated;
do $$
declare s jsonb;
begin
 s:=public.qa28_admin('subject',jsonb_build_object('title','Recette discipline  2026'));
 if s->>'id' is null then raise exception 'Missing id';end if;
 perform set_config('karanta.test_subject',s->>'id',true);
 if not exists(select from jsonb_array_elements(public.qa_team_v3()->'subjects') x where x->>'id'=s->>'id' and x->>'name'='Recette discipline 2026') then raise exception 'Not listed';end if;
 begin
   perform public.qa28_admin('subject',jsonb_build_object('id',s->>'id','title','Rename denied'));
   raise exception 'Unexpected rename';
 exception when insufficient_privilege then null;end;
 begin
   perform public.qa28_admin('subject',jsonb_build_object('title',' recette DISCIPLINE 2026 '));
   raise exception 'Duplicate accepted';
 exception when raise_exception then if sqlerrm not like 'Discipline déjà existante%' then raise;end if;end;
end$$;
reset role;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='teacher.f1c314@example.test'),true);
set local role authenticated;
do $$
declare s jsonb; b jsonb;
begin
 if not exists(select from jsonb_array_elements(public.qa_team_v3()->'subjects') x where x->>'id'=current_setting('karanta.test_subject')) then raise exception 'Not shared with teacher';end if;
 s:=public.qa28_admin('subject',jsonb_build_object('title','تفسير القرآن - اختبار'));
 b:=public.qa_team_v3('create',jsonb_build_object('title','Livre de recette','subject',s->>'id','share',true));
 if b->>'id' is null then raise exception 'Book not created';end if;
 perform set_config('karanta.test_subject2',s->>'id',true);
end$$;
reset role;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='eleve.a363e1@example.test'),true);
set local role authenticated;
do $$begin
 begin perform public.qa28_admin('subject','{"title":"Refus élève"}');raise exception 'Learner accepted';exception when insufficient_privilege then null;end;
end$$;
reset role;
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='parent.a8da2b@example.test'),true);
set local role authenticated;
do $$begin
 begin perform public.qa28_admin('subject','{"title":"Refus parent"}');raise exception 'Parent accepted';exception when insufficient_privilege then null;end;
end$$;
reset role;
do $$begin
 if (select count(*) from private.qa28_log where action='subject' and target in(current_setting('karanta.test_subject')::uuid,current_setting('karanta.test_subject2')::uuid))<>2 then raise exception 'Audit log missing';end if;
end$$;
select 'PASS assistant, professeur, discipline arabe, livre, doublon, refus renommage, élève et parent, journal' as test;
rollback;
