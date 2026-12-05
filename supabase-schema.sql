-- KONPURTEPA SAVDO: yangi loyiha uchun to‘liq schema.
-- SQL Editor'da bir marta ishga tushiring. service_role kalitini frontendga qo‘ymang.
create extension if not exists pgcrypto;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null default '', avatar_url text, phone text,
 district text check (district is null or district in ('Bodomhayot','Chilonzor','Boshbuloq','Tezkay','Galatut','Dasht','Boshqa hudud')),
 other_address text, role text not null default 'user' check(role in ('user','admin')),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.listings (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id) on delete cascade,
 title text not null check(char_length(title) between 3 and 90), price numeric(14,2) not null check(price>=0),
 condition text not null default 'used' check(condition in ('new','used')), category text not null,
 description text not null check(char_length(description) between 5 and 3000),
 district text not null check(district in ('Bodomhayot','Chilonzor','Boshbuloq','Tezkay','Galatut','Dasht','Boshqa hudud')),
 other_address text, images text[] not null default '{}', phone text,
 status text not null default 'active' check(status in ('active','sold','hidden','rejected')),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 constraint other_address_required check(district<>'Boshqa hudud' or nullif(trim(other_address),'') is not null),
 constraint max_ten_images check(cardinality(images)<=10)
);
create index if not exists listings_created_idx on public.listings(created_at desc);
create index if not exists listings_category_idx on public.listings(category);
create index if not exists listings_district_idx on public.listings(district);
create table if not exists public.conversations(
 id uuid primary key default gen_random_uuid(), listing_id uuid not null references public.listings(id) on delete cascade,
 buyer_id uuid not null references public.profiles(id) on delete cascade, seller_id uuid not null references public.profiles(id) on delete cascade,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 unique(listing_id,buyer_id), check(buyer_id<>seller_id)
);
create table if not exists public.conversation_members(
 conversation_id uuid not null references public.conversations(id) on delete cascade,
 user_id uuid not null references public.profiles(id) on delete cascade,
 joined_at timestamptz not null default now(), primary key(conversation_id,user_id)
);
create table if not exists public.messages(
 id uuid primary key default gen_random_uuid(), conversation_id uuid not null references public.conversations(id) on delete cascade,
 sender_id uuid not null references public.profiles(id) on delete cascade,
 body text not null check(char_length(trim(body)) between 1 and 2000), created_at timestamptz not null default now()
);
create index if not exists messages_conversation_idx on public.messages(conversation_id,created_at);
create table if not exists public.favorites(
 user_id uuid not null references public.profiles(id) on delete cascade,
 listing_id uuid not null references public.listings(id) on delete cascade,
 created_at timestamptz not null default now(), primary key(user_id,listing_id)
);
create table if not exists public.site_settings(
 id integer primary key check(id=1), settings jsonb not null default '{}'::jsonb,
 updated_by uuid references public.profiles(id), updated_at timestamptz not null default now()
);
insert into public.site_settings(id,settings) values(1,'{"brand_name":"KONPURTEPA SAVDO","tagline":"MAHALLIY E’LONLAR PLATFORMASI","hero_title":"Konpurtepada savdo yanada qulay!","hero_text":"Kerakli mahsulotni toping yoki o‘zingiznikini soting.","primary_color":"#789f8d","accent_color":"#a9c6d7","pattern":true,"pattern_opacity":12}'::jsonb) on conflict(id) do nothing;
create or replace function public.set_updated_at() returns trigger language plpgsql as $$ begin new.updated_at=now(); return new; end; $$;
drop trigger if exists profiles_updated_at on public.profiles;
create trigger profiles_updated_at before update on public.profiles for each row execute function public.set_updated_at();
drop trigger if exists listings_updated_at on public.listings;
create trigger listings_updated_at before update on public.listings for each row execute function public.set_updated_at();
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin insert into public.profiles(id,full_name,avatar_url) values(new.id,coalesce(new.raw_user_meta_data->>'full_name',new.raw_user_meta_data->>'name',''),coalesce(new.raw_user_meta_data->>'avatar_url',new.raw_user_meta_data->>'picture','')) on conflict(id) do nothing; return new; end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from public.profiles where id=auth.uid() and role='admin'); $$;
create or replace function public.is_conversation_member(p_id uuid) returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from public.conversation_members where conversation_id=p_id and user_id=auth.uid()); $$;
revoke all on function public.is_admin() from public; grant execute on function public.is_admin() to anon,authenticated;
revoke all on function public.is_conversation_member(uuid) from public; grant execute on function public.is_conversation_member(uuid) to authenticated;
alter table public.profiles enable row level security;
alter table public.listings enable row level security;
alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;
alter table public.messages enable row level security;
alter table public.favorites enable row level security;
alter table public.site_settings enable row level security;
-- Old version policy names are removed as well; PostgreSQL combines policies with OR.
drop policy if exists "profiles read authenticated" on public.profiles;
drop policy if exists "profiles insert self" on public.profiles;
drop policy if exists "profiles update self" on public.profiles;
drop policy if exists "active listings public read" on public.listings;
drop policy if exists "users create own listings" on public.listings;
drop policy if exists "owners update listings" on public.listings;
drop policy if exists "owners delete listings" on public.listings;
drop policy if exists "members read own memberships" on public.conversation_members;
drop policy if exists "members read own conversations" on public.conversations;
drop policy if exists "members read messages" on public.messages;
drop policy if exists "members send messages" on public.messages;
drop policy if exists "users manage own favorites" on public.favorites;
drop policy if exists "listing images public read" on storage.objects;
drop policy if exists "users upload own listing images" on storage.objects;
drop policy if exists "users update own listing images" on storage.objects;
drop policy if exists "users delete own listing images" on storage.objects;
drop policy if exists profiles_select_self on public.profiles;
create policy profiles_select_self on public.profiles for select to authenticated using(id=auth.uid() or public.is_admin());
drop policy if exists profiles_insert_self on public.profiles;
create policy profiles_insert_self on public.profiles for insert to authenticated with check(id=auth.uid() and role='user');
drop policy if exists profiles_update_self on public.profiles;
create policy profiles_update_self on public.profiles for update to authenticated using(id=auth.uid() or public.is_admin()) with check((id=auth.uid() and role='user') or public.is_admin());
drop policy if exists listings_public_read on public.listings;
create policy listings_public_read on public.listings for select to anon,authenticated using(status='active' or user_id=auth.uid() or public.is_admin());
drop policy if exists listings_insert_own on public.listings;
create policy listings_insert_own on public.listings for insert to authenticated with check(user_id=auth.uid());
drop policy if exists listings_update_owner_admin on public.listings;
create policy listings_update_owner_admin on public.listings for update to authenticated using(user_id=auth.uid() or public.is_admin()) with check(user_id=auth.uid() or public.is_admin());
drop policy if exists listings_delete_owner_admin on public.listings;
create policy listings_delete_owner_admin on public.listings for delete to authenticated using(user_id=auth.uid() or public.is_admin());
drop policy if exists favorites_own_all on public.favorites;
create policy favorites_own_all on public.favorites for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
drop policy if exists settings_public_read on public.site_settings;
create policy settings_public_read on public.site_settings for select to anon,authenticated using(true);
drop policy if exists settings_admin_write on public.site_settings;
create policy settings_admin_write on public.site_settings for all to authenticated using(public.is_admin()) with check(public.is_admin());
drop policy if exists conversation_members_select_self on public.conversation_members;
create policy conversation_members_select_self on public.conversation_members for select to authenticated using(public.is_conversation_member(conversation_id));
drop policy if exists conversations_select_member on public.conversations;
create policy conversations_select_member on public.conversations for select to authenticated using(public.is_conversation_member(id));
drop policy if exists messages_select_member on public.messages;
create policy messages_select_member on public.messages for select to authenticated using(public.is_conversation_member(conversation_id));
drop policy if exists messages_insert_member on public.messages;
create policy messages_insert_member on public.messages for insert to authenticated with check(sender_id=auth.uid() and public.is_conversation_member(conversation_id));
create or replace function public.get_or_create_conversation(p_listing_id uuid,p_other_user_id uuid) returns uuid language plpgsql security definer set search_path=public as $$
declare v_id uuid; v_seller uuid;
begin if auth.uid() is null then raise exception 'Authentication required'; end if;
 select user_id into v_seller from public.listings where id=p_listing_id and status='active';
 if v_seller is null then raise exception 'Listing unavailable'; end if;
 if v_seller<>p_other_user_id then raise exception 'Seller mismatch'; end if;
 if auth.uid()=v_seller then raise exception 'Cannot contact yourself'; end if;
 insert into public.conversations(listing_id,buyer_id,seller_id) values(p_listing_id,auth.uid(),v_seller)
 on conflict(listing_id,buyer_id) do update set updated_at=now() returning id into v_id;
 insert into public.conversation_members(conversation_id,user_id) values(v_id,v_seller),(v_id,auth.uid()) on conflict do nothing;
 return v_id; end; $$;
revoke all on function public.get_or_create_conversation(uuid,uuid) from public; grant execute on function public.get_or_create_conversation(uuid,uuid) to authenticated;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('listing-images','listing-images',true,6291456,array['image/jpeg','image/png','image/webp','image/svg+xml']) on conflict(id) do update set public=true,file_size_limit=6291456,allowed_mime_types=array['image/jpeg','image/png','image/webp','image/svg+xml'];
drop policy if exists listing_images_public_read on storage.objects;
create policy listing_images_public_read on storage.objects for select to anon,authenticated using(bucket_id='listing-images');
drop policy if exists listing_images_insert_own on storage.objects;
create policy listing_images_insert_own on storage.objects for insert to authenticated with check(bucket_id='listing-images' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists listing_images_update_own on storage.objects;
create policy listing_images_update_own on storage.objects for update to authenticated using(bucket_id='listing-images' and (storage.foldername(name))[1]=auth.uid()::text) with check(bucket_id='listing-images' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists listing_images_delete_own on storage.objects;
create policy listing_images_delete_own on storage.objects for delete to authenticated using(bucket_id='listing-images' and (storage.foldername(name))[1]=auth.uid()::text);
do $$ begin alter publication supabase_realtime add table public.messages; exception when duplicate_object then null; when undefined_object then null; end $$;
