-- L2.10.2 · Correctif intégré à migration_sequence.sh : prévenir la classe d'un direct reporté dans la V3. Rejouable, n'envoie rien lui-même.
-- La V3 enregistre un report avec le statut « rescheduled », absent de la file d'e-mails historique : ni avis de changement,
-- ni rappel au nouvel horaire. Le reste de la fonction, ses droits et les destinataires sont inchangés.
do $$
declare f regprocedure:='public.claim_due_live_email_notifications(integer)'; d text:=pg_get_functiondef(f::oid); n text;
begin
 if position('rescheduled' in d)>0 then return;end if;
 n:=replace(d,$q$s.notification_revision>1 and s.status in ('scheduled','live')$q$,$q$s.notification_revision>1 and s.status in ('scheduled','live','rescheduled')$q$);
 n:=replace(n,$q$where s.status='scheduled' and s.starts_at>now()$q$,$q$where s.status in ('scheduled','rescheduled') and s.starts_at>now()$q$);
 if (length(n)-length(replace(n,'rescheduled','')))/length('rescheduled')<>3 then raise exception 'Fonction historique différente : correctif non appliqué';end if;
 execute n;
end$$;
