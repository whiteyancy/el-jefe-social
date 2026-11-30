-- EL JEFE: harden private incoming-call Broadcast authorization.
-- Recreate the incoming-call policies so private channel joins explicitly
-- authorize only the signed-in user's own incoming-call topic.
drop policy if exists "jefe_call_user_receive" on realtime.messages;
drop policy if exists "jefe_call_user_send" on realtime.messages;

create policy "jefe_call_user_receive"
on realtime.messages
for select
to authenticated
using (
  realtime.topic() = 'jefe-call-user:' || (select auth.uid())::text
  and realtime.messages.extension = 'broadcast'
);

create policy "jefe_call_user_send"
on realtime.messages
for insert
to authenticated
with check (
  split_part(realtime.topic(), ':', 1) = 'jefe-call-user'
  and split_part(realtime.topic(), ':', 2) <> (select auth.uid())::text
  and realtime.messages.extension = 'broadcast'
);

