-- KONPURTEPA SAVDO database schema
-- Run the whole file in Supabase SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  avatar_url text,
  phone text,
  district text check (district is null or district in ('Bodomhayot','Chilonzor','Boshbuloq','Tezkay','Galatut','Dasht','Boshqa hudud')),
  other_address text,
  role text not null default 'user' check (role in ('user','admin')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.listings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null check (char_length(title) between 3 and 90),
  price numeric(14,2) not null check (price >= 0),
  condition text not null default 'used' check (condition in ('new','used')),
  category text not null,
  description text not null check (char_length(description) between 5 and 3000),
  district text not null check (district in ('Bodomhayot','Chilonzor','Boshbuloq','Tezkay','Galatut','Dasht','Boshqa hudud')),
  other_address text,
  images text[] not null default '{}',
  phone text,
  status text not null default 'active' check (status in ('active','sold','hidden','rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint other_address_required check (district <> 'Boshqa hudud' or nullif(trim(other_address),'') is not null),
  constraint max_ten_images check (cardinality(images) <= 10)
);
create index if not exists listings_created_idx on public.listings(created_at desc);
create index if not exists listings_category_idx on public.listings(category);
create index if not exists listings_district_idx on public.listings(district);
create index if not exists listings_user_idx on public.listings(user_id);

create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings(id) on delete cascade,
  buyer_id uuid not null references public.profiles(id) on delete cascade,
  seller_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(listing_id,buyer_id),
  check (buyer_id <> seller_id)
);
create table if not exists public.conversation_members (
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key(conversation_id,user_id)
);
create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(trim(body)) between 1 and 2000),
  created_at timestamptz not null default now()
);
create index if not exists messages_conversation_idx on public.messages(conversation_id,created_at);

create table if not exists public.favorites (
  user_id uuid not null references public.profiles(id) on delete cascade,
  listing_id uuid not null references public.listings(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(user_id,listing_id)
);

create or replace function public.set_updated_at()
returns trigger language plpgsql as $$ begin new.updated_at=now(); return new; end; $$;
drop trigger if exists profiles_updated_at on public.profiles;
create trigger profiles_updated_at before update on public.profiles for each row execute function public.set_updated_at();
drop trigger if exists listings_updated_at on public.listings;
create trigger listings_updated_at before update on public.listings for each row execute function public.set_updated_at();

-- Create a profile automatically for every new Google-authenticated user.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path=public as $$
begin
 insert into public.profiles(id,full_name,avatar_url)
 values(new.id,coalesce(new.raw_user_meta_data->>'full_name',new.raw_user_meta_data->>'name',''),coalesce(new.raw_user_meta_data->>'avatar_url',new.raw_user_meta_data->>'picture',''))
 on conflict(id) do nothing;
 return new;
end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.listings enable row level security;
alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;
alter table public.messages enable row level security;
alter table public.favorites enable row level security;

-- Profiles: signed-in users can view basic public profile data; users edit only themselves.
drop policy if exists "profiles read authenticated" on public.profiles;
create policy "profiles read authenticated" on public.profiles for select to authenticated using (true);
drop policy if exists "profiles insert self" on public.profiles;
create policy "profiles insert self" on public.profiles for insert to authenticated with check (id=auth.uid());
drop policy if exists "profiles update self" on public.profiles;
create policy "profiles update self" on public.profiles for update to authenticated using (id=auth.uid()) with check (id=auth.uid());

-- Anyone can browse active listings; owners can manage their own listings.
drop policy if exists "active listings public read" on public.listings;
create policy "active listings public read" on public.listings for select to anon,authenticated using (status='active' or user_id=auth.uid() or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin'));
drop policy if exists "users create own listings" on public.listings;
create policy "users create own listings" on public.listings for insert to authenticated with check (user_id=auth.uid());
drop policy if exists "owners update listings" on public.listings;
create policy "owners update listings" on public.listings for update to authenticated using (user_id=auth.uid() or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin')) with check (user_id=auth.uid() or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin'));
drop policy if exists "owners delete listings" on public.listings;
create policy "owners delete listings" on public.listings for delete to authenticated using (user_id=auth.uid() or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin'));

-- Helper avoids recursive RLS evaluation on conversation_members.
create or replace function public.is_conversation_member(p_conversation_id uuid)
returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from public.conversation_members m where m.conversation_id=p_conversation_id and m.user_id=auth.uid());
$$;
revoke all on function public.is_conversation_member(uuid) from public;
grant execute on function public.is_conversation_member(uuid) to authenticated;

-- Conversation and message access is limited to conversation members.
drop policy if exists "members read own memberships" on public.conversation_members;
create policy "members read own memberships" on public.conversation_members for select to authenticated using (public.is_conversation_member(conversation_id));
drop policy if exists "members read own conversations" on public.conversations;
create policy "members read own conversations" on public.conversations for select to authenticated using (public.is_conversation_member(id));
drop policy if exists "members read messages" on public.messages;
create policy "members read messages" on public.messages for select to authenticated using (public.is_conversation_member(conversation_id));
drop policy if exists "members send messages" on public.messages;
create policy "members send messages" on public.messages for insert to authenticated with check (sender_id=auth.uid() and public.is_conversation_member(conversation_id));

-- Secure RPC creates/reuses one conversation for a listing and adds its buyer and seller.
create or replace function public.get_or_create_conversation(p_listing_id uuid,p_other_user_id uuid)
returns uuid language plpgsql security definer set search_path=public as $$
declare v_id uuid; v_seller uuid;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 select user_id into v_seller from public.listings where id=p_listing_id and status='active';
 if v_seller is null then raise exception 'Listing unavailable'; end if;
 if v_seller<>p_other_user_id then raise exception 'Seller mismatch'; end if;
 if auth.uid()=v_seller then raise exception 'Cannot contact yourself'; end if;
 insert into public.conversations(listing_id,buyer_id,seller_id) values(p_listing_id,auth.uid(),v_seller)
 on conflict(listing_id,buyer_id) do update set updated_at=now() returning id into v_id;
 insert into public.conversation_members(conversation_id,user_id) values(v_id,v_seller),(v_id,auth.uid()) on conflict do nothing;
 return v_id;
end; $$;
revoke all on function public.get_or_create_conversation(uuid,uuid) from public;
grant execute on function public.get_or_create_conversation(uuid,uuid) to authenticated;

-- Favorites are private to each account.
drop policy if exists "users manage own favorites" on public.favorites;
create policy "users manage own favorites" on public.favorites for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());

-- Storage bucket for listing photos. Public read; only authenticated users upload into their own folder.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('listing-images','listing-images',true,6291456,array['image/jpeg','image/png','image/webp'])
on conflict(id) do update set public=true,file_size_limit=6291456,allowed_mime_types=array['image/jpeg','image/png','image/webp'];
drop policy if exists "listing images public read" on storage.objects;
create policy "listing images public read" on storage.objects for select to anon,authenticated using(bucket_id='listing-images');
drop policy if exists "users upload own listing images" on storage.objects;
create policy "users upload own listing images" on storage.objects for insert to authenticated with check(bucket_id='listing-images' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists "users update own listing images" on storage.objects;
create policy "users update own listing images" on storage.objects for update to authenticated using(bucket_id='listing-images' and (storage.foldername(name))[1]=auth.uid()::text) with check(bucket_id='listing-images' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists "users delete own listing images" on storage.objects;
create policy "users delete own listing images" on storage.objects for delete to authenticated using(bucket_id='listing-images' and (storage.foldername(name))[1]=auth.uid()::text);

-- Realtime for messages: enable from Supabase Dashboard if publication is not already configured.
do $$ begin alter publication supabase_realtime add table public.messages; exception when duplicate_object then null; when undefined_object then null; end $$;
