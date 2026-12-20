-- CircleMate v4: private rooms, admin approval, district and Instagram profile fields. Run once in a NEW Supabase project.
begin;
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;
-- Grant this role manually through the SQL editor to trusted platform administrators only.
create table private.platform_admins(user_id uuid primary key references auth.users on delete cascade,created_at timestamptz not null default now());
revoke all on private.platform_admins from public,anon,authenticated;
create table public.rooms (
  id uuid primary key default gen_random_uuid(), name text not null check(char_length(btrim(name)) between 1 and 80),
  description text not null default '' check(char_length(description)<=400), created_at timestamptz not null default now()
);
create table public.room_members (
  room_id uuid not null references public.rooms on delete cascade, user_id uuid not null references auth.users on delete cascade,
  role text not null default 'member' check(role in ('admin','member')), joined_at timestamptz not null default now(), primary key(room_id,user_id)
);
create table private.room_invites(room_id uuid primary key references public.rooms on delete cascade,code text not null unique,created_at timestamptz not null default now());
revoke all on private.room_invites from public,anon,authenticated;
-- Directory profiles represent PEOPLE, not login accounts. Only approved/published records live here.
create table public.profiles (
  id uuid primary key default gen_random_uuid(), room_id uuid not null references public.rooms on delete cascade,
  name text not null check(char_length(btrim(name)) between 1 and 80), age integer check(age between 13 and 120),
  district text not null default '' check(char_length(district)<=80),
  instagram_url text not null default '' check(instagram_url='' or instagram_url ~ '^https://www[.]instagram[.]com/[A-Za-z0-9._]{1,30}/$'),
  zodiac text not null default '' check(char_length(zodiac)<=30), mbti text not null default '' check(char_length(mbti)<=10),
  experience text not null default '' check(char_length(experience)<=1000), interests text[] not null default '{}' check(cardinality(interests)<=15),
  bio text not null default '' check(char_length(bio)<=1000), avatar_path text,
  created_by uuid references auth.users on delete set null, updated_at timestamptz not null default now(),
  unique(room_id,id), check(avatar_path is null or avatar_path like room_id::text||'/%')
);
create table public.room_fields (
  id uuid primary key default gen_random_uuid(), room_id uuid not null references public.rooms on delete cascade,
  label text not null check(char_length(btrim(label)) between 1 and 50),
  options text[] not null check(cardinality(options) between 1 and 30), position integer not null default 0,
  unique(room_id,label), unique(room_id,id)
);
create table public.profile_values (
  room_id uuid not null, field_id uuid not null, profile_id uuid not null, value text not null,
  primary key(field_id,profile_id),
  foreign key(room_id,field_id) references public.room_fields(room_id,id) on delete cascade,
  foreign key(room_id,profile_id) references public.profiles(room_id,id) on delete cascade
);
-- Pending and rejected submissions never enter the public directory.
create table public.profile_submissions (
  id uuid primary key default gen_random_uuid(), room_id uuid not null references public.rooms on delete cascade,
  submitted_by uuid references auth.users on delete set null,
  payload jsonb not null check(jsonb_typeof(payload)='object' and octet_length(payload::text)<=30000),
  consent_confirmed boolean not null check(consent_confirmed),
  status text not null default 'pending' check(status in ('pending','approved','rejected')),
  review_message text not null default '' check(char_length(review_message)<=500),
  published_profile_id uuid references public.profiles(id) on delete set null,
  reviewed_by uuid references auth.users on delete set null, reviewed_at timestamptz, created_at timestamptz not null default now()
);
create table public.favorites (
  room_id uuid not null, user_id uuid not null, target_profile_id uuid not null, created_at timestamptz not null default now(),
  primary key(room_id,user_id,target_profile_id), foreign key(room_id,user_id) references public.room_members on delete cascade,
  foreign key(room_id,target_profile_id) references public.profiles(room_id,id) on delete cascade
);
create index on public.room_members(user_id);
create index on public.profiles(room_id);
create index on public.room_fields(room_id,position);
create index on public.profile_values(room_id,field_id,value);
create index on public.profile_values(room_id,profile_id);
create index on public.profile_submissions(room_id,status,created_at);
create index on public.profile_submissions(submitted_by);
create index on public.profiles(avatar_path) where avatar_path is not null;

create function private.is_member(r uuid) returns boolean language sql stable security definer set search_path='' as $$
select auth.uid() is not null and exists(select 1 from public.room_members m where m.room_id=r and m.user_id=auth.uid());$$;
create function private.is_admin(r uuid) returns boolean language sql stable security definer set search_path='' as $$
select auth.uid() is not null and exists(select 1 from public.room_members m where m.room_id=r and m.user_id=auth.uid() and m.role='admin');$$;
create function private.is_platform_admin() returns boolean language sql stable security definer set search_path='' as $$
select auth.uid() is not null and exists(select 1 from private.platform_admins a where a.user_id=auth.uid());$$;
create function private.create_room(n text,d text default '') returns jsonb language plpgsql security definer set search_path='' as $$
declare r uuid;c text;
begin
  if not private.is_platform_admin() then raise exception 'Platform administrator access required';end if;
  insert into public.rooms(name,description) values(btrim(n),coalesce(d,'')) returning id into r;
  insert into public.room_members(room_id,user_id,role) values(r,auth.uid(),'admin');
  c:=upper(replace(gen_random_uuid()::text,'-',''));
  insert into private.room_invites(room_id,code) values(r,c);
  return jsonb_build_object('room_id',r,'code',c);
end $$;
-- An invitation can only join its matching room, never another room.
create function private.join_room_link(r uuid,c text)
returns uuid language plpgsql security definer set search_path='' as $$
declare target_room uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if c is null or char_length(btrim(c)) not between 1 and 128 then raise exception 'Invalid room invitation'; end if;
  select i.room_id into target_room
  from private.room_invites i
  where i.code=upper(btrim(c)) and (r is null or i.room_id=r)
  for share;
  if target_room is null then raise exception 'Invalid room invitation'; end if;
  insert into public.room_members(room_id,user_id,role)
  values(target_room,auth.uid(),'member') on conflict do nothing;
  return target_room;
end $$;
-- Only platform administrators list the rooms for which they hold the room-admin role.
create function private.managed_rooms() returns table(id uuid,name text,description text,created_at timestamptz) language sql stable security definer set search_path='' as $$
select r.id,r.name,r.description,r.created_at from public.rooms r
join public.room_members m on m.room_id=r.id
where private.is_platform_admin() and m.user_id=auth.uid() and m.role='admin'
order by r.created_at desc;
$$;
create function private.invite_code(r uuid,rotate boolean default false) returns text language plpgsql security definer set search_path='' as $$
declare c text;
begin
 if not private.is_admin(r) then raise exception 'Administrator access required';end if;
 if rotate then c:=upper(replace(gen_random_uuid()::text,'-',''));update private.room_invites set code=c,created_at=now() where room_id=r;end if;
 select code into c from private.room_invites where room_id=r;return c;
end $$;
create function private.leave_room(r uuid) returns void language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null then raise exception 'Authentication required';end if;
 if private.is_admin(r) then raise exception 'Room owners cannot leave';end if;
 delete from public.room_members where room_id=r and user_id=auth.uid();
end $$;
-- Validate full payload and all dynamic category selections server-side.
create function private.validate_payload(r uuid,p jsonb) returns void language plpgsql security definer set search_path='' as $$
declare kv record; a text;
begin
 if not private.is_member(r) then raise exception 'Room membership required';end if;
 if jsonb_typeof(p) is distinct from 'object' or octet_length(p::text)>30000 then raise exception 'Invalid profile';end if;
 if jsonb_typeof(p->'name') is distinct from 'string' or char_length(btrim(coalesce(p->>'name',''))) not between 1 and 80 then raise exception 'Invalid name';end if;
 if p ? 'age' and jsonb_typeof(p->'age') not in ('null','number') then raise exception 'Invalid age type';end if;
 if nullif(p->>'age','') is not null and (p->>'age')::integer not between 13 and 120 then raise exception 'Invalid age';end if;
 if exists(select 1 from jsonb_each(p) e where e.key in ('bio','experience','zodiac','mbti','district','instagram_url') and jsonb_typeof(e.value) <> 'string') then raise exception 'Invalid text field';end if;
 if char_length(coalesce(p->>'bio',''))>1000 or char_length(coalesce(p->>'experience',''))>1000 or char_length(coalesce(p->>'zodiac',''))>30 or char_length(coalesce(p->>'mbti',''))>10 then raise exception 'Profile text too long';end if;
 if char_length(coalesce(p->>'district',''))>80 then raise exception 'District too long';end if;
 if coalesce(p->>'instagram_url','')<>'' and (p->>'instagram_url') !~ '^https://www[.]instagram[.]com/[A-Za-z0-9._]{1,30}/$' then raise exception 'Invalid Instagram profile link';end if;
 if jsonb_typeof(coalesce(p->'interests','[]'::jsonb)) is distinct from 'array' or jsonb_array_length(coalesce(p->'interests','[]'::jsonb))>15 then raise exception 'Invalid interests';end if;
 if exists(select 1 from jsonb_array_elements(coalesce(p->'interests','[]'::jsonb)) x where jsonb_typeof(x)<>'string' or char_length(x#>>'{}')>100) then raise exception 'Invalid interest';end if;
 if jsonb_typeof(coalesce(p->'values','{}'::jsonb)) is distinct from 'object' then raise exception 'Invalid categories';end if;
 if exists(select 1 from jsonb_each(coalesce(p->'values','{}'::jsonb)) e where jsonb_typeof(e.value)<>'string') then raise exception 'Invalid category value';end if;
 for kv in select * from jsonb_each_text(coalesce(p->'values','{}'::jsonb)) loop
  if coalesce(kv.value,'')<>'' and not exists(select 1 from public.room_fields f where f.room_id=r and f.id::text=kv.key and kv.value=any(f.options)) then raise exception 'Invalid category option';end if;
 end loop;
 if p ? 'avatar_path' and jsonb_typeof(p->'avatar_path') not in ('null','string') then raise exception 'Invalid avatar';end if;
 a:=nullif(p->>'avatar_path','');
 if a is not null and a not like r::text||'/%' then raise exception 'Invalid avatar path';end if;
end $$;
-- Direct publishing/editing uses an admin-only atomic RPC.
create function private.save_person(r uuid,pid uuid,p jsonb) returns uuid language plpgsql security definer set search_path='' as $$
declare target uuid; kv record;
begin
 if not private.is_admin(r) then raise exception 'Administrator access required';end if;
 perform private.validate_payload(r,p);
 if pid is null then
  insert into public.profiles(room_id,name,age,district,instagram_url,zodiac,mbti,experience,interests,bio,avatar_path,created_by)
  values(r,btrim(p->>'name'),nullif(p->>'age','')::integer,coalesce(p->>'district',''),coalesce(p->>'instagram_url',''),coalesce(p->>'zodiac',''),coalesce(p->>'mbti',''),coalesce(p->>'experience',''),array(select jsonb_array_elements_text(coalesce(p->'interests','[]'::jsonb))),coalesce(p->>'bio',''),nullif(p->>'avatar_path',''),auth.uid()) returning id into target;
 else
  update public.profiles set name=btrim(p->>'name'),age=nullif(p->>'age','')::integer,district=coalesce(p->>'district',''),instagram_url=coalesce(p->>'instagram_url',''),zodiac=coalesce(p->>'zodiac',''),mbti=coalesce(p->>'mbti',''),experience=coalesce(p->>'experience',''),interests=array(select jsonb_array_elements_text(coalesce(p->'interests','[]'::jsonb))),bio=coalesce(p->>'bio',''),avatar_path=nullif(p->>'avatar_path',''),updated_at=now() where id=pid and room_id=r returning id into target;
  if target is null then raise exception 'Profile not found';end if;
 end if;
 delete from public.profile_values where room_id=r and profile_id=target;
 for kv in select * from jsonb_each_text(coalesce(p->'values','{}'::jsonb)) loop
  if coalesce(kv.value,'')<>'' then insert into public.profile_values(room_id,field_id,profile_id,value) values(r,kv.key::uuid,target,kv.value);end if;
 end loop;
 return target;
end $$;
create function private.submit_person(r uuid,p jsonb,consent boolean) returns uuid language plpgsql security definer set search_path='' as $$
declare sid uuid; a text;
begin
 if not private.is_member(r) then raise exception 'Room membership required';end if;
 if consent is distinct from true then raise exception 'Consent confirmation required';end if;
 perform private.validate_payload(r,p);
 a:=nullif(p->>'avatar_path','');
 if a is not null and a not like r::text||'/'||auth.uid()::text||'/%' then raise exception 'Invalid submission avatar';end if;
 insert into public.profile_submissions(room_id,submitted_by,payload,consent_confirmed) values(r,auth.uid(),jsonb_build_object('name',btrim(p->>'name'),'age',p->'age','district',coalesce(p->>'district',''),'instagram_url',coalesce(p->>'instagram_url',''),'zodiac',coalesce(p->>'zodiac',''),'mbti',coalesce(p->>'mbti',''),'experience',coalesce(p->>'experience',''),'bio',coalesce(p->>'bio',''),'interests',coalesce(p->'interests','[]'::jsonb),'values',coalesce(p->'values','{}'::jsonb),'avatar_path',a),true) returning id into sid;
 return sid;
end $$;
-- Approval locks the pending row and publishes the edited information atomically.
create function private.approve_person(sid uuid,p jsonb) returns uuid language plpgsql security definer set search_path='' as $$
declare s public.profile_submissions%rowtype; target uuid;
begin
 select * into s from public.profile_submissions where id=sid for update;
 if not found or not private.is_admin(s.room_id) then raise exception 'Administrator access required';end if;
 if s.status<>'pending' then raise exception 'Submission has already been reviewed';end if;
 target:=private.save_person(s.room_id,null,p);
 update public.profile_submissions set status='approved',reviewed_by=auth.uid(),reviewed_at=now(),published_profile_id=target where id=sid;
 return target;
end $$;
create function private.reject_person(sid uuid,message text default '') returns void language plpgsql security definer set search_path='' as $$
declare s public.profile_submissions%rowtype;
begin
 select * into s from public.profile_submissions where id=sid for update;
 if not found or not private.is_admin(s.room_id) then raise exception 'Administrator access required';end if;
 if s.status<>'pending' then raise exception 'Submission has already been reviewed';end if;
 update public.profile_submissions set status='rejected',review_message=left(coalesce(message,''),500),reviewed_at=now(),reviewed_by=auth.uid() where id=sid;
end $$;
-- Only admins edit categories; deleted options clear published group membership.
create function private.cleanup_field_values() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if not private.is_admin(new.room_id) then raise exception 'Administrator access required';end if;
 delete from public.profile_values where field_id=new.id and not(value=any(new.options));return new;
end $$;
create trigger cleanup_field_values after update of options on public.room_fields for each row execute function private.cleanup_field_values();
-- Photo access: pending images are visible only to their uploader and room admins.
-- Other members may see a photo only when a published profile references it.
create function private.avatar_readable(object_name text) returns boolean language plpgsql stable security definer set search_path='' as $$
declare rid uuid; uploader text;
begin
 if auth.uid() is null then return false;end if;
 if split_part(object_name,'/',1) !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then return false;end if;
 rid:=split_part(object_name,'/',1)::uuid;uploader:=split_part(object_name,'/',2);
 return private.is_member(rid) and (private.is_admin(rid) or uploader=auth.uid()::text or exists(select 1 from public.profiles where room_id=rid and avatar_path=object_name));
end $$;
create function private.avatar_uploadable(object_name text) returns boolean language plpgsql stable security definer set search_path='' as $$
declare rid uuid;
begin
 if auth.uid() is null or split_part(object_name,'/',1) !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then return false;end if;
 rid:=split_part(object_name,'/',1)::uuid;
 return private.is_member(rid) and split_part(object_name,'/',2)=auth.uid()::text;
end $$;
create function private.avatar_removable(object_name text) returns boolean language plpgsql stable security definer set search_path='' as $$
begin
 return private.avatar_uploadable(object_name) and not exists(select 1 from public.profiles where avatar_path=object_name) and not exists(select 1 from public.profile_submissions where payload->>'avatar_path'=object_name);
end $$;
-- Expose only invoker RPCs; privileged functions remain in a non-API schema.
create function public.create_room(n text,d text default '') returns jsonb language sql security invoker set search_path='' as $$select private.create_room(n,d);$$;
create function public.join_room_link(r uuid,c text) returns uuid language sql security invoker set search_path='' as $$select private.join_room_link(r,c);$$;
create function public.is_platform_admin() returns boolean language sql security invoker set search_path='' as $$select private.is_platform_admin();$$;
create function public.managed_rooms() returns table(id uuid,name text,description text,created_at timestamptz) language sql security invoker set search_path='' as $$select * from private.managed_rooms();$$;
create function public.invite_code(r uuid,rotate boolean default false) returns text language sql security invoker set search_path='' as $$select private.invite_code(r,rotate);$$;
create function public.leave_room(r uuid) returns void language sql security invoker set search_path='' as $$select private.leave_room(r);$$;
create function public.save_person(r uuid,pid uuid,p jsonb) returns uuid language sql security invoker set search_path='' as $$select private.save_person(r,pid,p);$$;
create function public.submit_person(r uuid,p jsonb,consent boolean) returns uuid language sql security invoker set search_path='' as $$select private.submit_person(r,p,consent);$$;
create function public.approve_person(sid uuid,p jsonb) returns uuid language sql security invoker set search_path='' as $$select private.approve_person(sid,p);$$;
create function public.reject_person(sid uuid,message text default '') returns void language sql security invoker set search_path='' as $$select private.reject_person(sid,message);$$;
revoke execute on all functions in schema private from public,anon,authenticated;
grant execute on function private.is_member(uuid),private.is_admin(uuid),private.create_room(text,text),private.join_room_link(uuid,text),private.is_platform_admin(),private.managed_rooms(),private.invite_code(uuid,boolean),private.leave_room(uuid),private.save_person(uuid,uuid,jsonb),private.submit_person(uuid,jsonb,boolean),private.approve_person(uuid,jsonb),private.reject_person(uuid,text),private.avatar_readable(text),private.avatar_uploadable(text),private.avatar_removable(text) to authenticated;
revoke execute on function public.create_room(text,text),public.join_room_link(uuid,text),public.is_platform_admin(),public.managed_rooms(),public.invite_code(uuid,boolean),public.leave_room(uuid),public.save_person(uuid,uuid,jsonb),public.submit_person(uuid,jsonb,boolean),public.approve_person(uuid,jsonb),public.reject_person(uuid,text) from public,anon;
grant execute on function public.create_room(text,text),public.join_room_link(uuid,text),public.is_platform_admin(),public.managed_rooms(),public.invite_code(uuid,boolean),public.leave_room(uuid),public.save_person(uuid,uuid,jsonb),public.submit_person(uuid,jsonb,boolean),public.approve_person(uuid,jsonb),public.reject_person(uuid,text) to authenticated;
alter table public.rooms enable row level security;
alter table public.room_members enable row level security;
alter table public.profiles enable row level security;
alter table public.room_fields enable row level security;
alter table public.profile_values enable row level security;
alter table public.profile_submissions enable row level security;
alter table public.favorites enable row level security;
revoke all on public.rooms,public.room_members,public.profiles,public.room_fields,public.profile_values,public.profile_submissions,public.favorites from anon,authenticated;
grant select,update,delete on public.rooms to authenticated;
grant select,delete on public.room_members,public.profiles to authenticated;
grant select,insert,update,delete on public.room_fields to authenticated;
grant select on public.profile_values,public.profile_submissions to authenticated;
grant select,insert,delete on public.favorites to authenticated;
create policy room_read on public.rooms for select to authenticated using(private.is_member(id));
create policy room_update on public.rooms for update to authenticated using(private.is_admin(id)) with check(private.is_admin(id));
create policy room_delete on public.rooms for delete to authenticated using(private.is_admin(id));
create policy member_read on public.room_members for select to authenticated using(user_id=auth.uid() or private.is_admin(room_id));
create policy member_remove on public.room_members for delete to authenticated using(private.is_admin(room_id) and role='member');
create policy profile_read on public.profiles for select to authenticated using(private.is_member(room_id));
create policy profile_delete on public.profiles for delete to authenticated using(private.is_admin(room_id));
create policy field_read on public.room_fields for select to authenticated using(private.is_member(room_id));
create policy field_insert on public.room_fields for insert to authenticated with check(private.is_admin(room_id));
create policy field_update on public.room_fields for update to authenticated using(private.is_admin(room_id)) with check(private.is_admin(room_id));
create policy field_delete on public.room_fields for delete to authenticated using(private.is_admin(room_id));
create policy value_read on public.profile_values for select to authenticated using(private.is_member(room_id));
create policy submission_read on public.profile_submissions for select to authenticated using(private.is_member(room_id) and (submitted_by=auth.uid() or private.is_admin(room_id)));
create policy favorite_read on public.favorites for select to authenticated using(private.is_member(room_id) and user_id=auth.uid());
create policy favorite_insert on public.favorites for insert to authenticated with check(private.is_member(room_id) and user_id=auth.uid());
create policy favorite_delete on public.favorites for delete to authenticated using(private.is_member(room_id) and user_id=auth.uid());
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('circlemate-avatars','circlemate-avatars',false,5242880,array['image/jpeg','image/png','image/webp']) on conflict(id) do nothing;
create policy avatars_read on storage.objects for select to authenticated using(bucket_id='circlemate-avatars' and private.avatar_readable(name));
create policy avatars_insert on storage.objects for insert to authenticated with check(bucket_id='circlemate-avatars' and private.avatar_uploadable(name));
create policy avatars_delete on storage.objects for delete to authenticated using(bucket_id='circlemate-avatars' and private.avatar_removable(name));
commit;
