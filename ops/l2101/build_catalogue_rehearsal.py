"""Generate a read/write/rollback SQL test for Karanta QA only, on synthetic data.
Never execute the generated script against production. The only persisted output
is the SQL text. Run the generated SQL in QA using the trusted database tool.
"""
from pathlib import Path
import sys
src = Path(__file__).with_name("catalogue_drafts_candidate.sql").read_text()
production_org = "390a6abd-8712-490c-8f8d-846165bf9f9f"
synthetic_org = "bed25b2c-9eb3-4f41-8dda-067f9462fa11"
assert src.count(production_org) == 1
draft = src.replace(production_org, synthetic_org)
sql = f"""begin;
set local karanta.release_stage='draft_import_confirmed';
insert into public.organizations(id,name,slug) values('{synthetic_org}','Répetition fictive L2.10.1','karanta-release-test-rollback');
insert into public.subjects(organization_id,name,slug,status) values('{synthetic_org}','Langue arabe','langue-arabe','published');
insert into public.books(organization_id,title,status) values('{synthetic_org}','Livre historique fictif','published');
{draft}
{draft}
do $$begin
 if (select count(*) from public.books where organization_id='{synthetic_org}')<>3 then raise exception 'livres';end if;
 if (select count(*) from public.courses where organization_id='{synthetic_org}' and status='draft')<>2 then raise exception 'courses';end if;
 if (select count(*) from public.lesson_resources where organization_id='{synthetic_org}' and status='processing' and distribution_authorized is false)<>10 then raise exception 'resources';end if;
 if (select count(*) from public.sessions where organization_id='{synthetic_org}' and status='draft')<>10 then raise exception 'sessions';end if;
 if not exists(select from public.books where organization_id='{synthetic_org}' and title='Livre historique fictif' and status='published') then raise exception 'historique';end if;
end$$;
set local role anon;
do $$begin
 if exists(select from public.lesson_resources where organization_id='{synthetic_org}') then raise exception 'ressources brouillon visibles';end if;
 if exists(select from public.books where organization_id='{synthetic_org}' and status='draft') then raise exception 'livres brouillon visibles';end if;
end$$;
reset role; rollback;
select 'PASS 2 livres / 10 vidéos en brouillon, relance idempotente, historique préservé, anonymes refusés, rollback' as result;
"""

if "--publish" in sys.argv:
    publish = Path(__file__).with_name("catalogue_publish_candidate.sql").read_text()
    assert publish.count(production_org) == 1
    publish = publish.replace(production_org, synthetic_org)
    sql = sql[:sql.index("reset role; rollback;")] + f"""
reset role; set local karanta.release_stage='publish_catalogue_confirmed';
{publish}
set local role anon; do $$begin
 if (select count(*) from public.lesson_resources where organization_id='{synthetic_org}' and status='active' and distribution_authorized is true and access_tier='free')<>10 then raise exception 'catalogue publié non accessible anonymes';end if;
end$$; reset role; rollback;
select 'PASS brouillons privés, 10 vidéos publiées et accessibles anonymes, rollback' as result;
"""
print(sql)
