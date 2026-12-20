-- CircleMate shared project: allow a signed-in user to join by exact invitation
-- code alone, or require the code to match a specified room UUID.
-- Existing members, room IDs, invitation codes, RLS and grants are preserved.
-- Apply after shared_project_schema.sql. This migration is safe to reapply.
begin;
create or replace function circlemate_private.join_room_link(r uuid,c text)
returns uuid language plpgsql security definer set search_path='' as $$
declare target_room uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if c is null or char_length(btrim(c)) not between 1 and 128 then raise exception 'Invalid room invitation'; end if;
  select i.room_id into target_room
  from circlemate_private.room_invites i
  where i.code=upper(btrim(c)) and (r is null or i.room_id=r)
  for share;
  if target_room is null then raise exception 'Invalid room invitation'; end if;
  insert into public.circlemate_room_members(room_id,user_id,role)
  values(target_room,auth.uid(),'member') on conflict do nothing;
  return target_room;
end $$;
revoke execute on function circlemate_private.join_room_link(uuid,text) from public,anon;
grant execute on function circlemate_private.join_room_link(uuid,text) to authenticated;
revoke execute on function public.circlemate_join_room_link(uuid,text) from public,anon;
grant execute on function public.circlemate_join_room_link(uuid,text) to authenticated;
commit;
