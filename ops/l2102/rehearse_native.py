"""Recette des accès sur une copie LOCALE restaurée et déjà migrée. Jamais en production.

Usage : python3 ops/l2102/rehearse_native.py <suite> | psql -h 127.0.0.1 ... -v ON_ERROR_STOP=1
Chaque suite crée des identités fictives puis se termine par ROLLBACK.
L25 (enregistrements Majliss) et L27 (audio corrigé) dépendent de fixtures QA absentes de la production.
"""
import sys
from pathlib import Path
p = Path(__file__).resolve().parent
qa = p.parents[1] / 'qa'
PROD, QA = '390a6abd-8712-490c-8f8d-846165bf9f9f', '889bf42c-6b84-480b-9cda-8a5b47046eee'
SUITES = ['isolation', 'permissions', 'study', 'l242', 'l242_access', 'l26', 'l28', 'l282', 'l29', 'l291']

GUARD = """set session authorization postgres;
begin;
set local lock_timeout='3s';
do $$begin
 if host(inet_server_addr())<>'127.0.0.1' or current_database() not like 'karanta\\_%' then raise exception 'Copie locale uniquement';end if;
 if to_regclass('private.kv3_23_staff') is null then raise exception 'Migration V3 absente';end if;
end$$;
"""

# Famille A dans la classe active, assistant et administrateur fictifs. L'élève réel est suspendu le temps du test.
FIXTURE = """do $fx$
declare org constant uuid:='%s'; g uuid; t uuid; e uuid:=gen_random_uuid(); pa uuid:=gen_random_uuid(); a uuid:=gen_random_uuid(); adm uuid:=gen_random_uuid();
 l uuid; b uuid; cr uuid; s uuid; m uuid; who uuid;
begin
 select id into strict g from private.kv3_24_groups;
 select actor into strict t from private.kv3_23_staff where kind='teacher' and active;
 update public.learner_cohort_memberships set status='suspended' where cohort_id=g;
 foreach who in array array[e,pa,a,adm] loop
  insert into auth.users(id,email,email_confirmed_at) values(who,who::text||'@example.test',now());
 end loop;
 update public.profiles set organization_id=org,profile_type=case when id=e then 'learner' else 'adult' end where id in(e,pa,a,adm);
 insert into public.organization_memberships(organization_id,user_id,role) values(org,e,'learner'),(org,pa,'parent'),(org,a,'class_manager'),(org,adm,'admin');
 insert into public.learner_profiles(organization_id,user_id,guardian_user_id,profile_id,full_name,birth_date) values(org,e,pa,e,'Famille A fictive',current_date-interval '25 years') returning id into l;
 insert into public.family_relationships(organization_id,parent_user_id,learner_user_id,parent_profile_id,child_profile_id) values(org,pa,e,pa,e);
 insert into public.learner_cohort_memberships(organization_id,cohort_id,learner_id,profile_id) values(org,g,l,e);
 update private.kv3_24_groups set pilot=true where id=g;
 insert into private.kv3_23_staff(actor,cohort,kind) values(a,g,'assistant');
 -- Portée Tajwid propre au test : l'affectation réelle ne l'accorde pas.
 select c.id,c.book_id into strict cr,b from public.courses c where c.organization_id=org and c.title='Hidayat al-Mustafid fi Ahkam at-Tajwid';
 insert into private.kv3_23_scope(actor,book) values(t,b),(a,b) on conflict do nothing;
 insert into public.course_cohorts(organization_id,course_id,cohort_id) values(org,cr,g) on conflict do nothing;
 select se.id into strict s from public.sessions se join public.lessons le on le.id=se.lesson_id join public.chapters ch on ch.id=le.chapter_id where le.course_id=cr order by ch.order_index,le.order_index,se.order_index limit 1;
 perform set_config('karanta.test_session',s::text,true);
 perform set_config('karanta.test_admin',adm::text,true);
 perform set_config('karanta.test_child',e::text,true);
 perform set_config('karanta.test_parent',pa::text,true);
 insert into public.live_sessions(organization_id,cohort_id,title,provider,host_user_id,starts_at,ends_at,status) values(org,g,'Séance fictive','other',t,now()-interval '3 hours',now()-interval '2 hours','completed') returning id into m;
 insert into private.kv3_24_lessons(id) values(m);
 insert into private.kv3_24_voice(lesson,learner,path,sender) values(m,l,'fictif/'||m::text,e);
end$fx$;
""" % PROD

# Quiz réel publié pour la seule durée du test (tous exigent aujourd'hui une remise et une validation).
QUIZ = """do $qz$
declare q uuid; q2 uuid; s uuid;
begin
 select z.id,a.session_id into strict q,s from public.quizzes z join public.activities a on a.id=z.activity_id where a.legacy_quiz_id=z.id
 and (select count(*) from public.quiz_questions k where k.quiz_id=z.id)=5 and exists(select from public.lesson_resources r where r.session_id=a.session_id and private.kv3_free_resource(r.id)) order by z.id limit 1;
 select z.id into strict q2 from public.quizzes z where z.id<>q and (select count(*) from public.quiz_questions k where k.quiz_id=z.id)=5 order by z.id limit 1;
 update public.activities set status='published',published_at=coalesce(published_at,now()),requires_submission=false,requires_validation=false where legacy_quiz_id=q;
 update public.quizzes set status='published' where id=q;
 insert into private.kv3_26_quizzes(quiz_id) values(q),(q2);
 insert into private.kv3_26_questions(question_id,concept,kind,hint,correction,source)
 select k.id,case when k.quiz_id=q2 then 'tajwid:' else 'test:' end||k.id,'comprehension','Indice','Correction','Test local' from public.quiz_questions k where k.quiz_id in(q,q2);
 perform set_config('karanta.test_quiz',q::text,true);
 perform set_config('karanta.test_quiz_session',s::text,true);
end$qz$;
"""

def sub(s, a, b):
    if a not in s:
        raise SystemExit('Adaptation impossible, texte absent : ' + a[:80])
    return s.replace(a, b)

def suite(name):
    if name == 'isolation':
        return (p / 'isolation_native_check.sql').read_text()
    path = {'permissions': p / 'permissions_check.sql', 'study': p / 'study_security_check.sql'}.get(name, qa / (name + '_check.sql'))
    s = path.read_text()
    if name not in ('permissions', 'study'):
        s = s.split('begin;', 1)[1].split('rollback;', 1)[0]
    s = s.replace(QA, PROD).replace('qa23_books.rev', 'kv3_23_books.rev')
    s = s.replace('private.qa29_feedback', 'private.kv3_feedback').replace('private.qa282_invites', 'private.kv3_invites')
    s = s.replace('private.qa_', 'private.kv3_').replace('private.qa', 'private.kv3_')
    s = s.replace("'31fe5d43-a524-4281-8b05-8ed232034c51'", "current_setting('karanta.test_session')::uuid")
    if name == 'l291':
        i = s.index(' select u.id into strict a'); j = s.index('\n', i)
        s = s[:i] + " a:=current_setting('karanta.test_admin')::uuid;" + s[j:]
        # Le professeur réel est le seul compte non fictif : son adresse doit déjà être confirmée.
    if name == 'l26':
        i = s.index(' if (select count(*) from private.kv3_26_quizzes)<>59'); j = s.index('\n', i); s = s[:i] + s[j:]
        i = s.index(' select s.id,q.id into strict sid,qid'); j = s.index('\n', i)
        s = s[:i] + " sid:=current_setting('karanta.test_quiz_session')::uuid; qid:=current_setting('karanta.test_quiz')::uuid;" + s[j:]
        # Second élève fictif : la production n'en a qu'un, déjà porteur d'une tentative.
        i = s.index(' select m.user_id into strict other_user'); j = s.index('\n', i)
        s = s[:i] + """ other_user:=gen_random_uuid(); insert into auth.users(id,email) values(other_user,other_user::text||'@example.test');
 update public.profiles set organization_id=org,profile_type='learner' where id=other_user;
 insert into public.organization_memberships(organization_id,user_id,role) values(org,other_user,'learner');""" + s[j:]
    return s

if __name__ == '__main__':
    if len(sys.argv) != 2 or sys.argv[1] not in SUITES:
        raise SystemExit('Suites : ' + ' '.join(SUITES))
    n = sys.argv[1]
    print(GUARD + FIXTURE + (QUIZ if n == 'l26' else '') + suite(n) + "\nrollback;\nselect 'PASS %s' as result;" % n)
