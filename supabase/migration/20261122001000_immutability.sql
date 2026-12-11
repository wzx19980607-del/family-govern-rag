-- SPDX-License-Identifier: Apache-2.0
-- Prevent accidental modification of live dimension configuration by admins.
-- Deliberate schema migration by an owner remains possible and must use cutover.
create function rag.block_embedding_config_change() returns trigger language plpgsql
set search_path=pg_catalog as $$ begin
 raise exception 'embedding configuration is immutable; use a reviewed migration and cutover';
end $$;
create trigger embedding_config_immutable before update or delete on rag.embedding_config
for each row execute function rag.block_embedding_config_change();
