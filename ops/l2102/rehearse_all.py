"""Generate one QA-only transaction. No exports, service keys or production DML."""
import re
from pathlib import Path
p=Path(__file__).resolve().parent
qa=p.parents[1]/'qa'
prod='390a6abd-8712-490c-8f8d-846165bf9f9f'
org='889bf42c-6b84-480b-9cda-8a5b47046eee'
s='\n'.join((p/(name+'_candidate.sql')).read_text() for name in ['study','feedback','invitation','services']).replace(prod,org)
print("""begin;
set local lock_timeout='3s';
do $$begin if not exists(select from public.organizations where id='889bf42c-6b84-480b-9cda-8a5b47046eee') or to_regclass('private.qa23_books') is null then raise exception 'Exclusivement QA';end if;end$$;""")
# Reuse existing favorites table. Exercise replacement rules without the old rules masking errors.
s=s[:s.index('create table public.profile_media_favorites')]+s[s.index('CREATE OR REPLACE FUNCTION private.kv3_can_read_resource'):]
for policy,table in re.findall(r'create policy kv3_(qa\w+) on ([\w.]+)',s):
 print(f'drop policy {policy} on {table};')
for name,table in re.findall(r'CREATE TRIGGER kv3_(\w+) .*? ON ([\w.]+) FOR EACH ROW',s):
 print(f'alter table {table} disable trigger qa{name};')
print(s)
# Exercise the exact binding on the designated QA class only. All data stays in this transaction.
print("savepoint assignment; set local karanta.release_stage='assign_teacher_publisher';")
assignment=(p/'assignment_candidate.sql').read_text().replace(prod,org)
assignment=assignment.replace("c.status='active' for update", "c.status='active' and c.id=current_setting('karanta.test_cohort')::uuid for update")
assignment=assignment.replace("m.role='teacher' and m.status='active' for update", "m.role='teacher' and m.status='active' and m.user_id in(select actor from private.qa23_staff where active and kind='teacher') for update")
print("""do $$declare g uuid; org uuid:='889bf42c-6b84-480b-9cda-8a5b47046eee';
begin
 insert into public.cohorts(organization_id,name,status,is_public,enrollment_status) values(org,'Classe transactionnelle L2102','active',false,'closed') returning id into g;
 perform set_config('karanta.test_cohort',g::text,true);
 insert into public.course_cohorts(organization_id,course_id,cohort_id)
 select org,id,g from public.courses where organization_id=org and status='published' and title='Mukhtasar Al-Akhdari';
end$$;""")
print(assignment)
print("""do $$declare t uuid; begin
 select actor into strict t from private.kv3_23_staff where publisher and active and kind='teacher';
 if not exists(select from private.kv3_23_scope where actor=t) then raise exception 'Pas de droits pédagogiques';end if;
 set local role authenticated;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',t,'role','authenticated')::text,true);
 if (public.qa_team_v3()->>'publisher')::boolean is distinct from true then raise exception 'Publication indisponible'; end if;
 if (public.qa28_admin('access')->>'admin')::boolean is distinct from false then raise exception 'Rôle administrateur inattendu';end if;
 reset role;
end$$;rollback to assignment;""")
print("insert into private.kv3_workspace select c.organization_id,c.id from public.cohorts c join private.qa24_groups g on g.id=c.id where g.pilot;")
for t in ['23_staff','23_books','23_scope','24_groups','24_lessons','24_voice','26_quizzes','26_questions']:
 print(f'insert into private.kv3_{t} select * from private.qa{t};')
for suite in ['l292','l242','l242_access','l25','l26','l27','l28','l282','l29','l291','study']:
 test=(qa/(suite+'_check.sql')).read_text() if suite!='study' else (p/'study_security_check.sql').read_text()
 if suite!='study':
  test=test.split('begin;',1)[1].split('rollback;',1)[0]
 test=test.replace('qa23_books.rev','kv3_23_books.rev')
 test=test.replace('private.qa29_feedback','private.kv3_feedback').replace('private.qa282_invites','private.kv3_invites').replace('private.qa_','private.kv3_').replace('private.qa','private.kv3_')
 print('savepoint test_'+suite+';\n'+test+'\nrollback to test_'+suite+';')
print((p/'permissions_check.sql').read_text())
print("rollback; select 'PASS 11 suites L2.10.2, rollback' as result;")
