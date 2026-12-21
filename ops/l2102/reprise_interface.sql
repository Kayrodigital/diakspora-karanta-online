-- L2.10.2 · Reprise de la V3 après un retour. Les liens saisis entre-temps dans l'ancienne interface deviennent privés,
-- puis les deux gardes sont réactivées. Une séance créée dans l'ancienne interface rejoint le planning V3.
-- La révision des avis est suspendue pendant la conversion, afin de n'envoyer aucun e-mail de modification à la classe.
-- Jouer en tant que postgres, avec ON_ERROR_STOP, dans une seule transaction.
begin;
set local lock_timeout='5s';
lock table public.live_sessions in share row exclusive mode;
alter table public.live_sessions disable trigger live_sessions_bump_notification_revision;
insert into private.kv3_24_lessons(id,room_url,replay_private)
select s.id,s.join_url,s.replay_url from public.live_sessions s join private.kv3_24_groups g on g.id=s.cohort_id
where s.join_url is not null or s.replay_url is not null
on conflict (id) do update set room_url=coalesce(excluded.room_url,private.kv3_24_lessons.room_url),
 replay_private=coalesce(excluded.replay_private,private.kv3_24_lessons.replay_private);
update public.live_sessions s set join_url=null,replay_url=null,
 recording_status=case when s.replay_url is not null and s.status='completed' then 'ready' else s.recording_status end
from private.kv3_24_groups g
where g.id=s.cohort_id and (s.join_url is not null or s.replay_url is not null);
alter table public.live_sessions enable trigger live_sessions_bump_notification_revision;
alter table public.live_sessions enable trigger kv3_242_no_public_room;
alter table public.live_sessions enable trigger kv3_282_guard;
commit;
