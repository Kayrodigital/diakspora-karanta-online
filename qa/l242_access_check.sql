-- Vérification ciblée de l'accès payant et des droits de publication. ROLLBACK.
begin;
do $$
declare l uuid; e uuid; a uuid; res uuid; book uuid; work jsonb; rev int; bad boolean;
begin
 select lp.id,lp.user_id into strict l,e from public.learner_profiles lp join public.learner_cohort_memberships lm on lm.learner_id=lp.id join private.qa24_groups q on q.id=lm.cohort_id where q.pilot and lm.status='active';
 select actor into strict a from private.qa23_staff where kind='assistant' and active;
 select r.id into strict res from public.lesson_resources r join public.sessions s on s.id=r.session_id join public.lessons le on le.id=s.lesson_id join public.courses c on c.id=le.course_id where c.title='Hidayat al-Mustafid fi Ahkam at-Tajwid' and s.id='31fe5d43-a524-4281-8b05-8ed232034c51' and r.resource_type='youtube' and r.status='active';
 set local role anon;
 if not exists(select from public.lesson_resources where id=res) then raise exception 'Ressource gratuite invisible';end if;
 reset role;
 update public.lesson_resources set access_tier='premium' where id=res;
 set local role anon;
 if exists(select from public.lesson_resources where id=res) then raise exception 'Premium anonyme exposé';end if;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',e,'role','authenticated')::text,true);
 if exists(select from public.lesson_resources where id=res) then raise exception 'Premium sans droit exposé';end if;
 reset role;
 insert into private.qa_resource_grants(resource_id,user_id,ends_at) values(res,e,now()+interval '1 hour');
 set local role authenticated;
 if not exists(select from public.lesson_resources where id=res) then raise exception 'Premium autorisé inaccessible';end if;
 reset role;
 update private.qa_resource_grants set revoked_at=now() where resource_id=res and user_id=e;
 set local role authenticated;
 if exists(select from public.lesson_resources where id=res) then raise exception 'Premium révoqué exposé';end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',a,'role','authenticated')::text,true);
 work:=public.qa_team_v3();
 if work->>'role'<>'assistant' or work->>'publisher' is distinct from 'false' then raise exception 'Rôle assistant incorrect';end if;
 book:=(work#>>'{books,0,id}')::uuid;
 if book is null then raise exception 'Fixture éditoriale manquante';end if;
 reset role;
 update private.qa23_books set stage='approved' where id=book returning qa23_books.rev into rev;
 set local role authenticated;
 bad:=false;begin perform public.qa_team_v3('publish',jsonb_build_object('book',book,'stage','approved','rev',rev,'rights',true,'confirm',true));exception when others then bad:=sqlerrm='Action non autorisée ou étape incomplète';end;
 if not bad then raise exception 'Assistant peut publier';end if;
end$$;
rollback;
select 'PASS L242: gratuit, Premium sans droit/accordé/révoqué, publication assistant refusée' as result;
