-- EL JEFE app-wide incoming-call signaling authorization.
-- Run this after deploying the matching app update.
create policy "jefe_call_user_receive"
on realtime.messages
for select
to authenticated
using (
  split_part(realtime.topic(), ':', 1) = 'jefe-call-user'
  and split_part(realtime.topic(), ':', 2) = auth.uid()::text
);

create policy "jefe_call_user_send"
on realtime.messages
for insert
to authenticated
with check (
  split_part(realtime.topic(), ':', 1) = 'jefe-call-user'
  and auth.uid()::text in (
    split_part(realtime.topic(), ':', 2)
  )
);
