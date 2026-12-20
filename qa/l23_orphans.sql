-- Uniquement pour les fichiers privés QA non rattachés, par leur déposant.
create function private.qa23_unused(path text) returns boolean language sql stable security definer set search_path='' as $$
 select split_part(path,'/',1)='qa23' and split_part(path,'/',3)=auth.uid()::text
 and private.qa23_access(split_part(path,'/',2))
 and not exists(select from public.lesson_resources r where r.storage_path=path)
 and not exists(select from private.qa23_books b, jsonb_array_elements(b.items) it, jsonb_array_elements(it->'files') f where f->>'path'=path)
$$;
revoke all on function private.qa23_unused(text) from public,anon;
grant execute on function private.qa23_unused(text) to authenticated;
create policy qa23_remove_unused on storage.objects for delete to authenticated
using (bucket_id='course-media' and owner_id=auth.uid()::text and private.qa23_unused(name));
