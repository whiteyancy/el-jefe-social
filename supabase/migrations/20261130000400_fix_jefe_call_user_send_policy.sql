-- Fix EL JEFE incoming-call channel permissions.
drop policy if exists "jefe_call_user_send" on realtime.messages;
create policy "jefe_call_user_send"
on realtime.messages
for insert
to authenticated
with check (
  split_part(realtime.topic(), ':', 1) = 'jefe-call-user'
  and auth.uid() is not null
);
