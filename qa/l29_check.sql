begin;
do $$
declare org constant uuid:='889bf42c-6b84-480b-9cda-8a5b47046eee'; a uuid; e uuid; f uuid; denied boolean; payload jsonb:='{"category":"cours","rating":4,"message":"QA test transaction uniquement"}';
begin
 select user_id into strict a from public.organization_memberships where organization_id=org and role='admin' and status='active' limit 1;
 select user_id into strict e from public.organization_memberships where organization_id=org and role='learner' and status='active' and user_id is not null limit 1;
 if has_function_privilege('anon','public.qa29_feedback(text,jsonb)','execute') or has_table_privilege('authenticated','private.qa29_feedback','select') then raise exception 'Privilege excessif';end if;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',e,'role','authenticated')::text,true);
 perform public.qa29_feedback('submit',payload);
 denied:=false;begin perform public.qa29_feedback('list');exception when insufficient_privilege then denied:=true;end;if not denied then raise exception 'lecture eleve';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',a,'role','authenticated')::text,true);
 select (x->>'id')::uuid into strict f from jsonb_array_elements(public.qa29_feedback('list')->'feedback') x where x->>'message'=payload->>'message';
 perform public.qa29_feedback('state',jsonb_build_object('id',f,'state','resolved'));
 perform set_config('request.jwt.claims',jsonb_build_object('sub',e,'role','authenticated')::text,true);
 denied:=false;begin perform public.qa29_feedback('state',jsonb_build_object('id',f,'state','new'));exception when insufficient_privilege then denied:=true;end;if not denied then raise exception 'edition eleve';end if;
 for i in 1..4 loop perform public.qa29_feedback('submit',payload);end loop;
 denied:=false;begin perform public.qa29_feedback('submit',payload);exception when raise_exception then denied:=true;end;if not denied then raise exception 'quota';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',gen_random_uuid(),'role','authenticated')::text,true);
 denied:=false;begin perform public.qa29_feedback('submit',payload);exception when insufficient_privilege then denied:=true;end;if not denied then raise exception 'non membre';end if;
 reset role;
end$$;
select 'PASS L29 feedback, admin, refus, quota' as result;
rollback;
