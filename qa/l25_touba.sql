-- QA uniquement. Autorisation explicite de diffusion gratuite en recette, 20/12/2026.
do $$
declare org uuid; v uuid; t uuid; n int;
begin
 select c.organization_id into strict org from private.qa24_groups q join public.cohorts c on c.id=q.id where q.pilot;
 select id into strict v from public.majliss_villages where organization_id=org and slug='touba-guinee' and status='draft';
 select id into strict t from public.majliss_teachers where organization_id=org and display_name='Oustaz Banfa Djondoya' and status='draft';
 if not exists(select from public.majliss_teacher_villages where organization_id=org and teacher_id=t and village_id=v) then raise exception 'Affectation absente';end if;
 select count(*) into n from public.majliss_recordings r join storage.objects o on o.bucket_id=r.storage_bucket and o.name=r.storage_path
 where r.organization_id=org and r.village_id=v and r.teacher_id=t and r.media_type='audio' and r.status='published' and r.review_status='approved'
 and r.access_tier='free' and r.published_at<=now() and r.mime_type=o.metadata->>'mimetype' and r.file_size_bytes=(o.metadata->>'size')::bigint;
 if n<>4 or (select count(*) from public.majliss_recordings where organization_id=org and village_id=v and teacher_id=t)<>4 then raise exception 'Fichiers ou autorisations non conformes';end if;
 update public.majliss_villages set status='published',published_at=now() where id=v;
 update public.majliss_teachers set status='published',published_at=now() where id=t;
end$$;
