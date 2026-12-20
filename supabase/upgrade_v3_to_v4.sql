-- Apply only to a database already using CircleMate v3. Back up first.
begin;
alter table public.profiles add column if not exists district text not null default '' check(char_length(district)<=80);
alter table public.profiles add column if not exists instagram_url text not null default '' check(instagram_url='' or instagram_url ~ '^https://www[.]instagram[.]com/[A-Za-z0-9._]{1,30}/$');
create or replace function private.validate_payload(r uuid,p jsonb) returns void language plpgsql security definer set search_path='' as $$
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
create or replace function private.save_person(r uuid,pid uuid,p jsonb) returns uuid language plpgsql security definer set search_path='' as $$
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
create or replace function private.submit_person(r uuid,p jsonb,consent boolean) returns uuid language plpgsql security definer set search_path='' as $$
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

commit;
