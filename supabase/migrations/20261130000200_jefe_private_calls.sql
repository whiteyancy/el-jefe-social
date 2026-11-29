-- EL JEFE private-call signaling authorization.
-- Run this in Supabase SQL Editor after deploying the matching app update.
-- Call channels are private and named jefe-call:<lower-user-uuid>:<higher-user-uuid>.
create policy "jefe_call_participants_receive"
on realtime.messages
for select
to authenticated
using (
  split_part(realtime.topic(), ':', 1) = 'jefe-call'
  and auth.uid()::text in (
    split_part(realtime.topic(), ':', 2),
    split_part(realtime.topic(), ':', 3)
  )
);

create policy "jefe_call_participants_send"
on realtime.messages
for insert
to authenticated
with check (
  split_part(realtime.topic(), ':', 1) = 'jefe-call'
  and auth.uid()::text in (
    split_part(realtime.topic(), ':', 2),
    split_part(realtime.topic(), ':', 3)
  )
);
