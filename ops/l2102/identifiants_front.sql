-- L2.10.2 · Variables de construction du site, à lire APRÈS la migration. Lecture seule.
-- Les identifiants de Nahou et Tajwid sont générés à l'import : ils changent à chaque migration et ne se recopient pas d'une base à l'autre.
-- Usage : psql -X -q -At -v ON_ERROR_STOP=1 -f ops/l2102/identifiants_front.sql
begin read only;
do $$declare s text; n int; org constant uuid:='390a6abd-8712-490c-8f8d-846165bf9f9f';begin
 foreach s in array array['Nahou Al-Wadih','Hidayat al-Mustafid fi Ahkam at-Tajwid','Mukhtasar Al-Akhdari','Tafsir du Coran'] loop
  select count(*) into n from public.books where organization_id=org and title=s and status='published';
  if n<>1 then raise exception 'Livre publié introuvable ou ambigu : % (%)',s,n;end if;
 end loop;
end$$;
select v.nom||'='||b.id from public.books b join (values
 (1,'VITE_KARANTA_NAHOU_ID','Nahou Al-Wadih'),(2,'VITE_KARANTA_TAJWID_ID','Hidayat al-Mustafid fi Ahkam at-Tajwid'),(3,'VITE_KARANTA_AKHDARI_ID','Mukhtasar Al-Akhdari'),(4,'VITE_KARANTA_TAFSIR_ID','Tafsir du Coran')) v(rang,nom,titre) on v.titre=b.title
where b.organization_id='390a6abd-8712-490c-8f8d-846165bf9f9f' and b.status='published' order by v.rang;
select 'VITE_KARANTA_FIRST_SESSION_ID='||s.id from public.sessions s join public.lessons l on l.id=s.lesson_id join public.chapters c on c.id=l.chapter_id join public.books b on b.id=c.book_id
where b.organization_id='390a6abd-8712-490c-8f8d-846165bf9f9f' and b.title='Mukhtasar Al-Akhdari' and s.status='published' order by c.order_index,l.order_index,s.order_index limit 1;
commit;
