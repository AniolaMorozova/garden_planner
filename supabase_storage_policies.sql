-- Supabase Storage: bucket і політики доступу для GardenPlan (ЛР №6)
-- виконати в Supabase → SQL Editor

-- 1. публічний bucket для фото (читання за посиланням без автентифікації),
--    обмеження: до 5 МБ, лише зображення JPEG/PNG
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('garden-photos', 'garden-photos', true, 5242880,
        array['image/jpeg', 'image/png'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- 2. політики (навчальний режим: завантаження без автентифікації Supabase,
--    бо користувачі входять через Firebase Auth). Лише в межах цього bucket.
create policy "garden-photos: read"
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'garden-photos');

create policy "garden-photos: upload"
  on storage.objects for insert to anon, authenticated
  with check (bucket_id = 'garden-photos');

-- update потрібен для x-upsert (перезапис файлу з тією ж назвою)
create policy "garden-photos: update"
  on storage.objects for update to anon, authenticated
  using (bucket_id = 'garden-photos');

create policy "garden-photos: delete"
  on storage.objects for delete to anon, authenticated
  using (bucket_id = 'garden-photos');
