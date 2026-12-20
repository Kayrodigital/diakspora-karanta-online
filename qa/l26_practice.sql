-- L2.6. Migration réservée à l’organisation de recette Karanta.
do $$begin if not exists(select from private.qa24_groups where pilot) then raise exception 'QA uniquement';end if;end$$;

create table private.qa26_quizzes(
 quiz_id uuid primary key references public.quizzes(id) on delete cascade
);
create table private.qa26_questions(
 question_id uuid primary key references public.quiz_questions(id) on delete cascade,
 concept text not null,
 kind text not null check(kind in ('vocabulaire','grammaire','comprehension','memorisation')),
 hint text not null,
 correction text not null,
 fragments text[] not null default '{}',
 source text not null
);
create table private.qa26_review_state(
 profile_id uuid not null references public.profiles(id) on delete cascade,
 concept text not null,
 question_id uuid not null references private.qa26_questions(question_id) on delete cascade,
 streak integer not null check(streak between 0 and 5),
 attempts integer not null check(attempts>0),
 errors integer not null check(errors between 0 and attempts),
 next_due timestamptz not null,
 last_correct boolean not null,
 last_answered_at timestamptz not null default now(),
 primary key(profile_id,concept)
);
create table private.qa26_submissions(
 profile_id uuid not null references public.profiles(id) on delete cascade,
 request_id uuid not null,
 quiz_id uuid not null references public.quizzes(id) on delete cascade,
 answer_fingerprint text not null,
 attempt_id uuid not null references public.quiz_attempts(id) on delete cascade,
 primary key(profile_id,request_id)
);
create table private.qa26_review_events(
 profile_id uuid not null references public.profiles(id) on delete cascade,
 request_id uuid not null,
 actor_user_id uuid not null references auth.users(id) on delete cascade,
 question_id uuid not null references private.qa26_questions(question_id) on delete cascade,
 option_id uuid not null references public.quiz_options(id) on delete cascade,
 is_correct boolean not null,
 answered_at timestamptz not null default now(),
 primary key(profile_id,request_id)
);
alter table private.qa26_quizzes enable row level security;
alter table private.qa26_questions enable row level security;
alter table private.qa26_review_state enable row level security;
alter table private.qa26_submissions enable row level security;
alter table private.qa26_review_events enable row level security;
revoke all on private.qa26_quizzes,private.qa26_questions,private.qa26_review_state,private.qa26_submissions,private.qa26_review_events from public,anon,authenticated;

create function private.qa26_registered(qid uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from private.qa26_quizzes where quiz_id=qid)
$$;
create function private.qa26_available(qid uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(
 select from private.qa26_quizzes x join public.quizzes q on q.id=x.quiz_id
 join public.activities a on a.id=q.activity_id and a.legacy_quiz_id=q.id and a.organization_id=q.organization_id
 join public.sessions s on s.id=a.session_id and s.lesson_id=q.lesson_id and s.organization_id=q.organization_id
 join public.lessons l on l.id=s.lesson_id and l.organization_id=q.organization_id
 where q.id=qid and q.status='published' and a.status='published' and a.published_at<=now()
 and s.status='published' and s.access_tier='free' and s.published_at<=now() and l.status='published'
 and exists(select from private.qa24_groups grp join public.cohorts c on c.id=grp.id where grp.pilot and c.organization_id=q.organization_id)
 and exists(select from public.lesson_resources r where r.session_id=s.id and r.access_tier='free' and r.correction_activity_id is null and private.qa_can_read_resource(r.id))
 )
$$;
create function private.qa26_profile(pid uuid,org uuid) returns boolean language sql stable security definer set search_path='' as $$
 select auth.uid() is not null and private.can_act_as_profile(pid)
 and exists(select from public.profiles p where p.id=pid and p.organization_id=org and p.status='active')
 and exists(select from public.organization_memberships m where m.user_id=auth.uid() and m.organization_id=org and m.status='active' and m.role in ('learner','parent'))
$$;
create function private.qa26_quiz_read(qid uuid) returns boolean language sql stable security definer set search_path='' as $$
 select not private.qa26_registered(qid) or private.qa26_available(qid) or coalesce(private.can_edit_quiz(qid),false)
 or exists(select from public.quizzes q where q.id=qid and private.can_manage_learning(q.organization_id))
$$;
create function private.qa26_question_read(qid uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from public.quiz_questions q where q.id=qid and private.qa26_quiz_read(q.quiz_id))
$$;
create function private.qa26_registered_attempt(aid uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from public.quiz_attempts a where a.id=aid and private.qa26_registered(a.quiz_id))
$$;
create function private.qa26_attempt_read(aid uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select from public.quiz_attempts a where a.id=aid and (private.can_act_as_profile(a.profile_id) or private.can_manage_learning(a.organization_id) or private.can_teach_profile(a.profile_id)))
$$;
revoke all on function private.qa26_registered(uuid), private.qa26_available(uuid), private.qa26_profile(uuid,uuid), private.qa26_quiz_read(uuid), private.qa26_question_read(uuid),private.qa26_registered_attempt(uuid),private.qa26_attempt_read(uuid) from public,anon,authenticated;
grant execute on function private.qa26_registered(uuid),private.qa26_quiz_read(uuid),private.qa26_question_read(uuid),private.qa26_registered_attempt(uuid),private.qa26_attempt_read(uuid) to authenticated;
-- Les lectures historiques restent soumises à leurs politiques existantes.
create policy qa26_quiz_guard on public.quizzes as restrictive for select to authenticated using(private.qa26_quiz_read(id));
create policy qa26_question_guard on public.quiz_questions as restrictive for select to authenticated using(private.qa26_quiz_read(quiz_id));
create policy qa26_option_guard on public.quiz_options as restrictive for select to authenticated using(private.qa26_question_read(question_id));
-- Les scores de recette viennent exclusivement de la procédure de notation.
create policy qa26_attempt_insert_guard on public.quiz_attempts as restrictive for insert to authenticated with check(not private.qa26_registered(quiz_id));
create policy qa26_attempt_update_guard on public.quiz_attempts as restrictive for update to authenticated using(not private.qa26_registered(quiz_id)) with check(not private.qa26_registered(quiz_id));
create policy qa26_attempt_delete_guard on public.quiz_attempts as restrictive for delete to authenticated using(not private.qa26_registered(quiz_id));
create policy qa26_answer_insert_guard on public.quiz_answers as restrictive for insert to authenticated with check(not private.qa26_registered_attempt(attempt_id));
create policy qa26_answer_update_guard on public.quiz_answers as restrictive for update to authenticated using(not private.qa26_registered_attempt(attempt_id)) with check(not private.qa26_registered_attempt(attempt_id));
create policy qa26_answer_delete_guard on public.quiz_answers as restrictive for delete to authenticated using(not private.qa26_registered_attempt(attempt_id));
create policy qa26_answer_read_guard on public.quiz_answers as restrictive for select to authenticated using(not private.qa26_registered_attempt(attempt_id) or private.qa26_attempt_read(attempt_id));
create policy qa26_answer_family_read on public.quiz_answers for select to authenticated using(private.qa26_registered_attempt(attempt_id) and private.qa26_attempt_read(attempt_id));

-- Répétition espacée simple : erreur +10 min ; succès dus +1/+3/+7/+14/+30 jours.
-- Les bonnes réponses répétées trop tôt ne font pas progresser un palier.
create function private.qa26_apply_answer(pid uuid,qid uuid,correct boolean) returns void language plpgsql security definer set search_path='' as $$
declare k text; nxt timestamptz; prev private.qa26_review_state; step integer; t timestamptz:=now();
begin
 select concept into strict k from private.qa26_questions where question_id=qid;
 perform pg_advisory_xact_lock(hashtextextended(pid::text||':'||k,0));
 select * into prev from private.qa26_review_state where profile_id=pid and concept=k;
 if not correct then step:=0;nxt:=t+interval '10 minutes';
 elsif prev.profile_id is null then step:=1;nxt:=t+interval '1 day';
 elsif prev.next_due>t then step:=prev.streak;nxt:=prev.next_due;
 else step:=least(prev.streak+1,5);nxt:=t+make_interval(days=>(array[1,3,7,14,30])[step]);end if;
 insert into private.qa26_review_state(profile_id,concept,question_id,streak,attempts,errors,next_due,last_correct,last_answered_at)
 values(pid,k,qid,step,1,case when correct then 0 else 1 end,nxt,correct,t)
 on conflict(profile_id,concept) do update set question_id=excluded.question_id,streak=excluded.streak,attempts=private.qa26_review_state.attempts+1,errors=private.qa26_review_state.errors+case when correct then 0 else 1 end,next_due=excluded.next_due,last_correct=excluded.last_correct,last_answered_at=excluded.last_answered_at;
end$$;
create function private.qa26_after_quiz_answer() returns trigger language plpgsql security definer set search_path='' as $$
declare pid uuid;
begin
 if exists(select from private.qa26_questions where question_id=new.question_id) then
 select profile_id into strict pid from public.quiz_attempts where id=new.attempt_id and status='graded';
 perform private.qa26_apply_answer(pid,new.question_id,new.is_correct);
 end if;
 return new;
end$$;
revoke all on function private.qa26_apply_answer(uuid,uuid,boolean),private.qa26_after_quiz_answer() from public,anon,authenticated;
create trigger qa26_answer_review_state after insert on public.quiz_answers for each row execute function private.qa26_after_quiz_answer();

create function private.qa26_validate_answers(qid uuid,answers jsonb) returns void language plpgsql stable security definer set search_path='' as $$
declare n integer;
begin
 if not private.qa26_available(qid) then raise exception 'Quiz indisponible' using errcode='42501';end if;
 select count(*) into n from public.quiz_questions where quiz_id=qid;
 if jsonb_typeof(answers) is distinct from 'array' or n=0 then raise exception 'Réponses invalides' using errcode='22023';end if;
 if jsonb_array_length(answers)<>n or (select count(distinct x->>'question_id') from jsonb_array_elements(answers) x)<>n then raise exception 'Une réponse par question est requise' using errcode='22023';end if;
 if exists(select from jsonb_array_elements(answers) x where jsonb_typeof(x->'selected_option_ids') is distinct from 'array') then raise exception 'Option invalide' using errcode='22023';end if;
 if exists(select from jsonb_array_elements(answers) x
 left join public.quiz_questions q on q.id=(x->>'question_id')::uuid and q.quiz_id=qid
 left join public.quiz_options o on o.question_id=q.id and o.id=(x->'selected_option_ids'->>0)::uuid
 where q.id is null or o.id is null or jsonb_array_length(x->'selected_option_ids')<>1) then raise exception 'Option invalide' using errcode='22023';end if;
end$$;
create function private.qa26_feedback(qid uuid,oid uuid) returns jsonb language sql stable security definer set search_path='' as $$
 select jsonb_build_object('question_id',q.id,'is_correct',coalesce(k.is_correct,false),'correct_option_ids',(
 select jsonb_agg(o2.id order by o2.order_index) from public.quiz_options o2 join public.quiz_option_keys k2 on k2.option_id=o2.id and k2.is_correct where o2.question_id=q.id
 ),'explanation',m.correction,'source',m.source)
 from public.quiz_questions q join private.qa26_questions m on m.question_id=q.id
 join public.quiz_options o on o.question_id=q.id and o.id=oid join public.quiz_option_keys k on k.option_id=o.id where q.id=qid
$$;
create function private.qa26_question_json(qid uuid) returns jsonb language sql stable security definer set search_path='' as $$
 select jsonb_build_object('id',q.id,'prompt',q.prompt,'kind',m.kind,'hint',m.hint,'fragments',m.fragments,'options',
 coalesce((select jsonb_agg(jsonb_build_object('id',o.id,'label',o.label) order by o.order_index) from public.quiz_options o where o.question_id=q.id),'[]'::jsonb))
 from public.quiz_questions q join private.qa26_questions m on m.question_id=q.id where q.id=qid
$$;
revoke all on function private.qa26_validate_answers(uuid,jsonb),private.qa26_feedback(uuid,uuid),private.qa26_question_json(uuid) from public,anon,authenticated;

create function public.qa26_catalog(p_session uuid) returns jsonb language sql stable security definer set search_path='' as $$
 select coalesce(jsonb_agg(jsonb_build_object('id',q.id,'title',q.title,'description',q.description,'questions',
 coalesce((select jsonb_agg(private.qa26_question_json(k.id) order by k.order_index) from public.quiz_questions k where k.quiz_id=q.id),'[]'::jsonb)) order by a.order_index),'[]'::jsonb)
 from public.quizzes q join public.activities a on a.id=q.activity_id where a.session_id=p_session and private.qa26_available(q.id)
$$;
create function public.qa26_submit(p_quiz uuid,p_answers jsonb,p_profile uuid default null,p_request uuid default null) returns jsonb language plpgsql security definer set search_path='' as $$
declare org uuid; aid uuid; result jsonb; sc numeric; fingerprint text; old private.qa26_submissions;
begin
 perform private.qa26_validate_answers(p_quiz,p_answers);
 select organization_id into strict org from public.quizzes where id=p_quiz;
 if p_profile is not null then
 if not private.qa26_profile(p_profile,org) or p_request is null then raise exception 'Profil inaccessible' using errcode='42501';end if;
 fingerprint:=md5(p_answers::text);
 perform pg_advisory_xact_lock(hashtextextended(p_profile::text||p_request::text,0));
 select * into old from private.qa26_submissions where profile_id=p_profile and request_id=p_request;
 if found then
 if old.quiz_id<>p_quiz or old.answer_fingerprint<>fingerprint then raise exception 'Tentative déjà utilisée' using errcode='22023';end if;
 aid:=old.attempt_id;select score into sc from public.quiz_attempts where id=aid;
 else
 select t.attempt_id,t.score into strict aid,sc from public.submit_quiz_attempt(p_quiz,p_answers,p_profile) t;
 insert into private.qa26_submissions values(p_profile,p_request,p_quiz,fingerprint,aid);
 end if;
 end if;
 select jsonb_agg(private.qa26_feedback(q.id,(x->'selected_option_ids'->>0)::uuid) order by q.order_index),
 round(100.0*sum(case when k.is_correct then q.points else 0 end)/greatest(sum(q.points),1),2)
 into result,sc from jsonb_array_elements(p_answers) x join public.quiz_questions q on q.id=(x->>'question_id')::uuid
 join public.quiz_option_keys k on k.option_id=(x->'selected_option_ids'->>0)::uuid;
 return jsonb_build_object('score',sc,'attempt_id',aid,'saved',p_profile is not null,'feedback',result);
end$$;
create function public.qa26_review_list(p_profile uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare org uuid; cards jsonb; recent jsonb; due integer; learnt integer; misses integer;
begin
 select organization_id into org from public.profiles where id=p_profile;
 if not coalesce(private.qa26_profile(p_profile,org),false) then raise exception 'Profil inaccessible' using errcode='42501';end if;
 select coalesce(jsonb_agg(jsonb_build_object('question',private.qa26_question_json(r.question_id),'concept',r.concept,'streak',r.streak,'attempts',r.attempts,'errors',r.errors,'due_at',r.next_due,'due',r.next_due<=now(),'session_id',s.id,'session_title',s.title) order by (r.next_due<=now()) desc,r.next_due,r.concept),'[]'::jsonb),
 count(*) filter(where r.next_due<=now()),count(*) filter(where r.streak>=3),coalesce(sum(r.errors),0)
 into cards,due,learnt,misses from private.qa26_review_state r join public.quiz_questions qq on qq.id=r.question_id join public.quizzes q on q.id=qq.quiz_id join public.activities a on a.id=q.activity_id join public.sessions s on s.id=a.session_id
 where r.profile_id=p_profile and q.organization_id=org and private.qa26_available(q.id);
 select coalesce(jsonb_agg(x order by x.submitted_at desc),'[]'::jsonb) into recent from (
 select t.id,t.score,t.submitted_at,s.id as session_id,s.title as session_title from public.quiz_attempts t join public.quizzes q on q.id=t.quiz_id join public.activities a on a.id=q.activity_id join public.sessions s on s.id=a.session_id
 where t.profile_id=p_profile and t.organization_id=org and t.status='graded' and private.qa26_available(q.id) order by t.submitted_at desc limit 12) x;
 return jsonb_build_object('cards',cards,'due',due,'consolidated',learnt,'errors',misses,'recent',recent);
end$$;
create function public.qa26_review_answer(p_profile uuid,p_question uuid,p_option uuid,p_request uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare org uuid; qid uuid; k text; answer jsonb; old private.qa26_review_events; next_state private.qa26_review_state;
begin
 select q.organization_id,q.quiz_id,m.concept into org,qid,k from public.quiz_questions q join private.qa26_questions m on m.question_id=q.id where q.id=p_question;
 if p_request is null or not coalesce(private.qa26_profile(p_profile,org),false) or not private.qa26_available(qid) then raise exception 'Révision inaccessible' using errcode='42501';end if;
 if not exists(select from private.qa26_review_state where profile_id=p_profile and concept=k) then raise exception 'Révision inaccessible' using errcode='42501';end if;
 answer:=private.qa26_feedback(p_question,p_option);
 if answer is null then raise exception 'Option invalide' using errcode='22023';end if;
 perform pg_advisory_xact_lock(hashtextextended(p_profile::text||p_request::text,0));
 perform pg_advisory_xact_lock(hashtextextended('qa26-profile:'||p_profile::text,0));
 select * into old from private.qa26_review_events where profile_id=p_profile and request_id=p_request;
 if found then
 if old.question_id<>p_question or old.option_id<>p_option then raise exception 'Tentative déjà utilisée' using errcode='22023';end if;
 else
 insert into private.qa26_review_events(profile_id,request_id,actor_user_id,question_id,option_id,is_correct) values(p_profile,p_request,auth.uid(),p_question,p_option,(answer->>'is_correct')::boolean);
 perform private.qa26_apply_answer(p_profile,p_question,(answer->>'is_correct')::boolean);
 end if;
 select * into strict next_state from private.qa26_review_state where profile_id=p_profile and concept=k;
 return answer||jsonb_build_object('due_at',next_state.next_due,'streak',next_state.streak);
end$$;
revoke all on function public.qa26_catalog(uuid), public.qa26_submit(uuid,jsonb,uuid,uuid),public.qa26_review_list(uuid),public.qa26_review_answer(uuid,uuid,uuid,uuid) from public,anon,authenticated;
grant execute on function public.qa26_catalog(uuid),public.qa26_submit(uuid,jsonb,uuid,uuid) to anon,authenticated;
grant execute on function public.qa26_review_list(uuid),public.qa26_review_answer(uuid,uuid,uuid,uuid) to authenticated;
CREATE OR REPLACE FUNCTION public.submit_quiz_attempt(p_quiz_id uuid, p_answers jsonb, p_profile_id uuid DEFAULT NULL::uuid)
 RETURNS TABLE(attempt_id uuid, score numeric)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_user_id uuid := (SELECT auth.uid());
  v_profile_id uuid;
  v_quiz public.quizzes%ROWTYPE;
  v_attempt_id uuid;
  v_attempt_number integer;
  v_score numeric(5,2);
  v_question_count integer;
  v_answer_count integer;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF p_profile_id IS NULL THEN
    SELECT profile.id INTO STRICT v_profile_id
    FROM public.profiles AS profile
    WHERE profile.auth_user_id = v_user_id;
  ELSE
    v_profile_id := p_profile_id;
  END IF;

  IF NOT private.can_act_as_profile(v_profile_id) THEN
    RAISE EXCEPTION 'Profile access denied' USING ERRCODE = '42501';
  END IF;

  IF jsonb_typeof(p_answers) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'Answers must be an array' USING ERRCODE = '22023';
  END IF;

  IF private.qa26_registered(p_quiz_id) THEN
    PERFORM pg_advisory_xact_lock(hashtextextended('qa26-profile:'||v_profile_id::text,0));
  END IF;

  SELECT * INTO v_quiz
  FROM public.quizzes
  WHERE id = p_quiz_id
  FOR UPDATE;

  IF NOT FOUND
    OR v_quiz.status <> 'published'
    OR (CASE WHEN private.qa26_registered(p_quiz_id) THEN NOT coalesce(private.qa26_profile(v_profile_id,v_quiz.organization_id) AND private.qa26_available(p_quiz_id),false) ELSE NOT private.can_profile_access_lesson(v_profile_id,v_quiz.lesson_id) END)
    OR NOT EXISTS (
      SELECT 1 FROM public.profiles AS profile
      WHERE profile.id = v_profile_id
        AND profile.organization_id = v_quiz.organization_id
    )
  THEN
    RAISE EXCEPTION 'Quiz unavailable' USING ERRCODE = '42501';
  END IF;

  IF private.qa26_registered(p_quiz_id) THEN PERFORM private.qa26_validate_answers(p_quiz_id,p_answers); END IF;

  SELECT count(*) INTO v_question_count
  FROM public.quiz_questions
  WHERE quiz_id = p_quiz_id;

  SELECT count(DISTINCT (answer->>'question_id')::uuid) INTO v_answer_count
  FROM jsonb_array_elements(p_answers) AS answer;

  IF v_question_count = 0 OR v_answer_count <> v_question_count OR jsonb_array_length(p_answers) <> v_question_count THEN
    RAISE EXCEPTION 'Every quiz question must have exactly one answer' USING ERRCODE = '22023';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM jsonb_array_elements(p_answers) AS answer
    LEFT JOIN public.quiz_questions AS question
      ON question.id = (answer->>'question_id')::uuid
     AND question.quiz_id = p_quiz_id
    WHERE question.id IS NULL
      OR jsonb_typeof(answer->'selected_option_ids') <> 'array'
      OR EXISTS (
        SELECT 1
        FROM jsonb_array_elements_text(answer->'selected_option_ids') AS selected(option_id)
        LEFT JOIN public.quiz_options AS option
          ON option.id = selected.option_id::uuid
         AND option.question_id = question.id
        WHERE option.id IS NULL
      )
  ) THEN
    RAISE EXCEPTION 'Invalid quiz answer' USING ERRCODE = '22023';
  END IF;

  SELECT coalesce(max(attempt_number), 0) + 1 INTO v_attempt_number
  FROM public.quiz_attempts
  WHERE quiz_id = p_quiz_id AND profile_id = v_profile_id;

  IF v_quiz.max_attempts IS NOT NULL AND v_attempt_number > v_quiz.max_attempts THEN
    RAISE EXCEPTION 'Maximum attempts reached' USING ERRCODE = '22023';
  END IF;

  SELECT round(
    100 * coalesce(sum(
      CASE WHEN ARRAY(
        SELECT key.option_id
        FROM public.quiz_option_keys AS key
        JOIN public.quiz_options AS option ON option.id = key.option_id
        WHERE option.question_id = question.id AND key.is_correct
        ORDER BY key.option_id
      ) = ARRAY(
        SELECT selected.option_id::uuid
        FROM jsonb_array_elements_text(answer->'selected_option_ids') AS selected(option_id)
        ORDER BY selected.option_id::uuid
      ) THEN question.points ELSE 0 END
    ), 0) / greatest(sum(question.points), 1), 2
  ) INTO v_score
  FROM public.quiz_questions AS question
  JOIN jsonb_array_elements(p_answers) AS answer
    ON (answer->>'question_id')::uuid = question.id
  WHERE question.quiz_id = p_quiz_id;

  INSERT INTO public.quiz_attempts (
    organization_id, quiz_id, user_id, profile_id, status, score,
    submitted_at, graded_at, attempt_number
  ) VALUES (
    v_quiz.organization_id, p_quiz_id, v_user_id, v_profile_id, 'graded', v_score,
    now(), now(), v_attempt_number
  ) RETURNING id INTO v_attempt_id;

  INSERT INTO public.quiz_answers (
    organization_id, attempt_id, question_id, selected_option_ids,
    is_correct, points_awarded
  )
  SELECT
    v_quiz.organization_id, v_attempt_id, question.id,
    ARRAY(
      SELECT selected.option_id::uuid
      FROM jsonb_array_elements_text(answer->'selected_option_ids') AS selected(option_id)
    ),
    ARRAY(
      SELECT key.option_id
      FROM public.quiz_option_keys AS key
      JOIN public.quiz_options AS option ON option.id = key.option_id
      WHERE option.question_id = question.id AND key.is_correct
      ORDER BY key.option_id
    ) = ARRAY(
      SELECT selected.option_id::uuid
      FROM jsonb_array_elements_text(answer->'selected_option_ids') AS selected(option_id)
      ORDER BY selected.option_id::uuid
    ),
    CASE WHEN ARRAY(
      SELECT key.option_id
      FROM public.quiz_option_keys AS key
      JOIN public.quiz_options AS option ON option.id = key.option_id
      WHERE option.question_id = question.id AND key.is_correct
      ORDER BY key.option_id
    ) = ARRAY(
      SELECT selected.option_id::uuid
      FROM jsonb_array_elements_text(answer->'selected_option_ids') AS selected(option_id)
      ORDER BY selected.option_id::uuid
    ) THEN question.points ELSE 0 END
  FROM public.quiz_questions AS question
  JOIN jsonb_array_elements(p_answers) AS answer
    ON (answer->>'question_id')::uuid = question.id
  WHERE question.quiz_id = p_quiz_id;

  IF NOT private.qa26_registered(p_quiz_id) THEN
  UPDATE public.progress
  SET status = 'completed', completed_at = now()
  WHERE organization_id = v_quiz.organization_id
    AND user_id = v_profile_id
    AND lesson_id = v_quiz.lesson_id;

  IF NOT FOUND THEN
    INSERT INTO public.progress (organization_id, user_id, lesson_id, status, completed_at)
    VALUES (v_quiz.organization_id, v_profile_id, v_quiz.lesson_id, 'completed', now());
  END IF;

  END IF;

  RETURN QUERY SELECT v_attempt_id, v_score;
END;
$function$
;
revoke all on function public.submit_quiz_attempt(uuid,jsonb,uuid) from public,anon;
grant execute on function public.submit_quiz_attempt(uuid,jsonb,uuid) to authenticated;
