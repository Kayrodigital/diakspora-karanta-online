"""Generate SQL for QA only. Never run on production."""
import argparse
from pathlib import Path
p=Path(__file__).resolve().parent
root=p.parent.parent
ap=argparse.ArgumentParser()
ap.add_argument("suite",choices=["study","l292","l242","feedback","invitation"])
a=ap.parse_args()
name="feedback" if a.suite=="feedback" else "study"
candidate=(p/(name+"_candidate.sql")).read_text().replace("390a6abd-8712-490c-8f8d-846165bf9f9f","889bf42c-6b84-480b-9cda-8a5b47046eee")
if a.suite=="invitation":
    candidate+="\n"+(p/"invitation_candidate.sql").read_text().replace("390a6abd-8712-490c-8f8d-846165bf9f9f","889bf42c-6b84-480b-9cda-8a5b47046eee")
if a.suite=="study":
    test=(p/"study_security_check.sql").read_text()
    print("begin;\n"+candidate+"\n"+test+"\nrollback;\nselect 'PASS sécurité étude' as result;")
else:
    test=(root/"qa"/("l29_check.sql" if a.suite=="feedback" else "l282_check.sql" if a.suite=="invitation" else a.suite+"_check.sql")).read_text()
    if a.suite=="feedback":
        test=test.replace("'private.qa29_feedback'","'private.kv3_feedback'")
    print(test.replace("begin;","begin;\n"+candidate,1))
