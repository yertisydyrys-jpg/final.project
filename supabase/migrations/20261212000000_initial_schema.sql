create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null default '',
  role text not null default 'customer'
    check (role in ('customer', 'admin')),
  created_at timestamptz not null default now()
);

create table public.catalog_items (
  id uuid primary key default gen_random_uuid(),
  title text not null check (length(trim(title)) > 0),
  brand text not null default '',
  category text not null check (length(trim(category)) > 0),
  price numeric(12, 2) not null check (price >= 0),
  description text not null default '',
  stock integer not null default 0 check (stock >= 0),
  specifications jsonb not null default '{}'::jsonb
    check (jsonb_typeof(specifications) = 'object'),
  image_url text not null default '',
  rating numeric(2, 1) not null default 0 check (rating between 0 and 5),
  published_at timestamptz not null default now()
);

create index catalog_items_published_at_idx
  on public.catalog_items (published_at desc);
create index catalog_items_category_idx
  on public.catalog_items (category);

alter table public.profiles enable row level security;
alter table public.catalog_items enable row level security;

grant select on public.profiles to authenticated;
grant select on public.catalog_items to anon, authenticated;
grant insert, update, delete on public.catalog_items to authenticated;

create policy "Users can read their own profile"
  on public.profiles for select
  to authenticated
  using (id = (select auth.uid()));

create policy "Catalog items are readable by everyone"
  on public.catalog_items for select
  to anon, authenticated
  using (true);

create policy "Admins can create catalog items"
  on public.catalog_items for insert
  to authenticated
  with check (
    exists (
      select 1 from public.profiles
      where id = (select auth.uid()) and role = 'admin'
    )
  );

create policy "Admins can update catalog items"
  on public.catalog_items for update
  to authenticated
  using (
    exists (
      select 1 from public.profiles
      where id = (select auth.uid()) and role = 'admin'
    )
  )
  with check (
    exists (
      select 1 from public.profiles
      where id = (select auth.uid()) and role = 'admin'
    )
  );

create policy "Admins can delete catalog items"
  on public.catalog_items for delete
  to authenticated
  using (
    exists (
      select 1 from public.profiles
      where id = (select auth.uid()) and role = 'admin'
    )
  );

create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', '')
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

insert into storage.buckets (id, name, public)
values ('catalog-images', 'catalog-images', true)
on conflict (id) do update set public = excluded.public;

create policy "Catalog images are publicly readable"
  on storage.objects for select
  to anon, authenticated
  using (bucket_id = 'catalog-images');

create policy "Admins can upload catalog images"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'catalog-images'
    and exists (
      select 1 from public.profiles
      where id = (select auth.uid()) and role = 'admin'
    )
  );

create policy "Admins can update catalog images"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'catalog-images'
    and exists (
      select 1 from public.profiles
      where id = (select auth.uid()) and role = 'admin'
    )
  )
  with check (
    bucket_id = 'catalog-images'
    and exists (
      select 1 from public.profiles
      where id = (select auth.uid()) and role = 'admin'
    )
  );

create policy "Admins can delete catalog images"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'catalog-images'
    and exists (
      select 1 from public.profiles
      where id = (select auth.uid()) and role = 'admin'
    )
  );

insert into public.catalog_items (
  id, title, brand, category, price, description, stock,
  specifications, image_url, rating, published_at
)
values
  (
    '00000000-0000-4000-8000-000000000001',
    'Everyday Backpack', '', 'Accessories', 59.99,
    'A lightweight, water-resistant backpack with a padded laptop sleeve and room for all your daily essentials.',
    20, '{"material":"Water-resistant fabric","feature":"Padded laptop sleeve"}',
    'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?w=900',
    4.8, '2026-10-12T00:00:00Z'
  ),
  (
    '00000000-0000-4000-8000-000000000002',
    'Studio Headphones', '', 'Electronics', 89.50,
    'Comfortable over-ear headphones with rich sound and a foldable design for listening at home or on the go.',
    15, '{"type":"Over-ear","feature":"Foldable"}',
    'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=900',
    4.6, '2026-10-10T00:00:00Z'
  ),
  (
    '00000000-0000-4000-8000-000000000003',
    'Classic Wristwatch', '', 'Accessories', 124.00,
    'A minimal everyday watch with a clean dial, stainless steel case, and a comfortable adjustable strap.',
    12, '{"case":"Stainless steel","strap":"Adjustable"}',
    'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=900',
    4.9, '2026-10-08T00:00:00Z'
  ),
  (
    '00000000-0000-4000-8000-000000000004',
    'Instant Camera', '', 'Electronics', 74.95,
    'Capture spontaneous moments and turn them into prints with this easy-to-use instant camera.',
    8, '{"type":"Instant camera"}',
    'https://images.unsplash.com/photo-1516035069371-29a1b244cc32?w=900',
    4.5, '2026-10-05T00:00:00Z'
  )
on conflict (id) do nothing;
