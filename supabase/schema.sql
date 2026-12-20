-- CircleMate: run once in the SQL editor of a NEW Supabase project.
begin;
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;

create table public.rooms (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(btrim(name)) between 1 and 80),
  description text not null default '' check (char_length(description) <= 400),
  created_at timestamptz not null default now()
);
create table public.room_members (
  room_id uuid not null references public.rooms on delete cascade,
  user_id uuid not null references auth.users on delete cascade,
  role text not null default 'member' check (role in ('admin','member')),
  joined_at timestamptz not null default now(),
  primary key (room_id,user_id)
);
create table private.room_invites (
  room_id uuid primary key references public.rooms on delete cascade,
  code text not null unique,
  created_at timestamptz not null default now()
);
revoke all on private.room_invites from public, anon, authenticated;

create table public.profiles (
  room_id uuid not null,
  user_id uuid not null,
  name text not null check (char_length(btrim(name)) between 1 and 80),
  age integer check (age between 13 and 120),
  zodiac text not null default '',
  mbti text not null default '',
  experience text not null default '' check (char_length(experience) <= 1000),
  interests text[] not null default '{}' check (cardinality(interests) <= 15),
  bio text not null default '' check (char_length(bio) <= 1000),
  avatar_path text,
  updated_at timestamptz not null default now(),
  primary key(room_id,user_id),
  foreign key(room_id,user_id) references public.room_members on delete cascade,
  check (avatar_path is null or avatar_path like room_id::text || '/' || user_id::text || '/%')
);
create table public.room_fields (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.rooms on delete cascade,
  label text not null check (char_length(btrim(label)) between 1 and 50),
  options text[] not null check (cardinality(options) between 1 and 30),
  position integer not null default 0,
  unique(room_id,label), unique(room_id,id)
);
create table public.profile_values (
  room_id uuid not null,
  field_id uuid not null,
  user_id uuid not null,
  value text not null,
  primary key(field_id,user_id),
  foreign key(room_id,field_id) references public.room_fields(room_id,id) on delete cascade,
  foreign key(room_id,user_id) references public.profiles(room_id,user_id) on delete cascade
);
create table public.favorites (
  room_id uuid not null,
  user_id uuid not null,
  target_user_id uuid not null,
  created_at timestamptz not null default now(),
  primary key(room_id,user_id,target_user_id),
  foreign key(room_id,user_id) references public.room_members on delete cascade,
  foreign key(room_id,target_user_id) references public.profiles(room_id,user_id) on delete cascade,
  check (user_id <> target_user_id)
);
create index on public.room_members(user_id);
create index on public.room_fields(room_id,position);
create index on public.profile_values(room_id,field_id,value);
create index on public.profile_values(room_id,user_id);

-- Private helpers are not exposed as REST RPCs. Each checks the current auth user.
create function private.is_member(r uuid) returns boolean language sql stable security definer set search_path = ''
as $$ select auth.uid() is not null and exists (select 1 from public.room_members m where m.room_id=r and m.user_id=auth.uid()); $$;
create function private.is_admin(r uuid) returns boolean language sql stable security definer set search_path = ''
as $$ select auth.uid() is not null and exists (select 1 from public.room_members m where m.room_id=r and m.user_id=auth.uid() and m.role='admin'); $$;

create function private.create_room(n text, d text default '') returns jsonb language plpgsql security definer set search_path = '' as $$
declare r uuid; c text;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if char_length(btrim(n)) not between 1 and 80 then raise exception 'Invalid room name'; end if;
  insert into public.rooms(name,description) values(btrim(n),coalesce(d,'')) returning id into r;
  insert into public.room_members(room_id,user_id,role) values(r,auth.uid(),'admin');
  c := upper(substr(replace(gen_random_uuid()::text,'-',''),1,12));
  insert into private.room_invites(room_id,code) values(r,c);
  return jsonb_build_object('room_id',r,'code',c);
end $$;
create function private.join_room(c text) returns uuid language plpgsql security definer set search_path = '' as $$
declare r uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select i.room_id into r from private.room_invites i where i.code=upper(btrim(c));
  if r is null then raise exception 'Invalid invitation code'; end if;
  insert into public.room_members(room_id,user_id,role) values(r,auth.uid(),'member') on conflict do nothing;
  return r;
end $$;
create function private.invite_code(r uuid, rotate boolean default false) returns text language plpgsql security definer set search_path = '' as $$
declare c text;
begin
  if not private.is_admin(r) then raise exception 'Administrator access required'; end if;
  if rotate then
    c := upper(substr(replace(gen_random_uuid()::text,'-',''),1,12));
    update private.room_invites set code=c,created_at=now() where room_id=r;
  end if;
  select code into c from private.room_invites where room_id=r;
  return c;
end $$;
create function private.leave_room(r uuid) returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if private.is_admin(r) then raise exception 'Room owners cannot leave; delete the room instead'; end if;
  delete from public.room_members where room_id=r and user_id=auth.uid();
end $$;

-- Invoker RPCs delegate to private, explicitly authenticated functions.
create function public.create_room(n text,d text default '') returns jsonb language sql security invoker set search_path='' as $$select private.create_room(n,d);$$;
create function public.join_room(c text) returns uuid language sql security invoker set search_path='' as $$select private.join_room(c);$$;
create function public.invite_code(r uuid,rotate boolean default false) returns text language sql security invoker set search_path='' as $$select private.invite_code(r,rotate);$$;
create function public.leave_room(r uuid) returns void language sql security invoker set search_path='' as $$select private.leave_room(r);$$;

revoke execute on all functions in schema private from public,anon;
grant execute on all functions in schema private to authenticated;
revoke execute on function public.create_room(text,text),public.join_room(text),public.invite_code(uuid,boolean),public.leave_room(uuid) from public,anon;
grant execute on function public.create_room(text,text),public.join_room(text),public.invite_code(uuid,boolean),public.leave_room(uuid) to authenticated;

-- Reject arbitrary category values; remove old assignments when options disappear.
create function private.check_field_value() returns trigger language plpgsql security invoker set search_path='' as $$
begin
  if not exists(select 1 from public.room_fields f where f.id=new.field_id and f.room_id=new.room_id and new.value=any(f.options)) then
    raise exception 'Invalid category option';
  end if;
  return new;
end $$;
create trigger validate_field_value before insert or update on public.profile_values for each row execute function private.check_field_value();
create function private.cleanup_field_values() returns trigger language plpgsql security definer set search_path='' as $$
begin
  if not private.is_admin(new.room_id) then raise exception 'Administrator access required'; end if;
  delete from public.profile_values where field_id=new.id and not(value=any(new.options));
  return new;
end $$;
create trigger cleanup_field_values after update of options on public.room_fields for each row execute function private.cleanup_field_values();
revoke execute on function private.check_field_value(),private.cleanup_field_values() from public,anon;

alter table public.rooms enable row level security;
alter table public.room_members enable row level security;
alter table public.profiles enable row level security;
alter table public.room_fields enable row level security;
alter table public.profile_values enable row level security;
alter table public.favorites enable row level security;

revoke all on public.rooms,public.room_members,public.profiles,public.room_fields,public.profile_values,public.favorites from anon,authenticated;
grant select,update,delete on public.rooms to authenticated;
grant select,delete on public.room_members to authenticated;
grant select,insert,update,delete on public.profiles,public.room_fields,public.profile_values,public.favorites to authenticated;

create policy room_read on public.rooms for select to authenticated using(private.is_member(id));
create policy room_update on public.rooms for update to authenticated using(private.is_admin(id)) with check(private.is_admin(id));
create policy room_delete on public.rooms for delete to authenticated using(private.is_admin(id));
create policy member_read on public.room_members for select to authenticated using(private.is_member(room_id));
create policy member_remove on public.room_members for delete to authenticated using(private.is_admin(room_id) and role='member');

create policy profile_read on public.profiles for select to authenticated using(private.is_member(room_id));
create policy profile_insert on public.profiles for insert to authenticated with check(private.is_member(room_id) and user_id=auth.uid());
create policy profile_update on public.profiles for update to authenticated using(private.is_member(room_id) and user_id=auth.uid()) with check(private.is_member(room_id) and user_id=auth.uid());
create policy profile_delete on public.profiles for delete to authenticated using(private.is_member(room_id) and user_id=auth.uid());

create policy field_read on public.room_fields for select to authenticated using(private.is_member(room_id));
create policy field_insert on public.room_fields for insert to authenticated with check(private.is_admin(room_id));
create policy field_update on public.room_fields for update to authenticated using(private.is_admin(room_id)) with check(private.is_admin(room_id));
create policy field_delete on public.room_fields for delete to authenticated using(private.is_admin(room_id));

create policy value_read on public.profile_values for select to authenticated using(private.is_member(room_id));
create policy value_insert on public.profile_values for insert to authenticated with check(private.is_member(room_id) and user_id=auth.uid());
create policy value_update on public.profile_values for update to authenticated using(private.is_member(room_id) and user_id=auth.uid()) with check(private.is_member(room_id) and user_id=auth.uid());
create policy value_delete on public.profile_values for delete to authenticated using(private.is_member(room_id) and user_id=auth.uid());

create policy favorite_read on public.favorites for select to authenticated using(private.is_member(room_id) and user_id=auth.uid());
create policy favorite_insert on public.favorites for insert to authenticated with check(private.is_member(room_id) and user_id=auth.uid());
create policy favorite_delete on public.favorites for delete to authenticated using(private.is_member(room_id) and user_id=auth.uid());

-- Private avatar bucket. Paths are room UUID / user UUID / image filename.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('circlemate-avatars','circlemate-avatars',false,5242880,array['image/jpeg','image/png','image/webp']) on conflict(id) do nothing;
create policy avatars_read on storage.objects for select to authenticated
using(bucket_id='circlemate-avatars' and private.is_member(case when (storage.foldername(name))[1] ~ '^[0-9a-f-]{36}$' then (storage.foldername(name))[1]::uuid end));
create policy avatars_insert on storage.objects for insert to authenticated
with check(bucket_id='circlemate-avatars' and (storage.foldername(name))[2]=auth.uid()::text and private.is_member(case when (storage.foldername(name))[1] ~ '^[0-9a-f-]{36}$' then (storage.foldername(name))[1]::uuid end));
create policy avatars_update on storage.objects for update to authenticated
using(bucket_id='circlemate-avatars' and (storage.foldername(name))[2]=auth.uid()::text and private.is_member(case when (storage.foldername(name))[1] ~ '^[0-9a-f-]{36}$' then (storage.foldername(name))[1]::uuid end))
with check(bucket_id='circlemate-avatars' and (storage.foldername(name))[2]=auth.uid()::text and private.is_member(case when (storage.foldername(name))[1] ~ '^[0-9a-f-]{36}$' then (storage.foldername(name))[1]::uuid end));
create policy avatars_delete on storage.objects for delete to authenticated
using(bucket_id='circlemate-avatars' and (storage.foldername(name))[2]=auth.uid()::text and private.is_member(case when (storage.foldername(name))[1] ~ '^[0-9a-f-]{36}$' then (storage.foldername(name))[1]::uuid end));
commit;
