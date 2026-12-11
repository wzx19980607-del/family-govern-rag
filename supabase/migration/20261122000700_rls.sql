-- SPDX-License-Identifier: Apache-2.0
-- Deny direct application access to ALL tables, including future RLS tables.
do $$ declare r record; begin
 for r in select tablename from pg_catalog.pg_tables where schemaname = 'rag' loop
  execute format('alter table rag.%I enable row level security',r.tablename);
  execute format('revoke all on table rag.%I from public, anon, authenticated',r.tablename);
 end loop;
end $$;
revoke all on all sequences in schema rag from public, anon, authenticated;
-- No permissive policies are installed. The sole read path is the guarded RPC.
