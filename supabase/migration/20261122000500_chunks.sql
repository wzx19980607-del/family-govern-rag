-- SPDX-License-Identifier: Apache-2.0
-- A fixed typmod is generated from configuration at initial deployment only.
do $$
declare dims integer;
begin
 select embedding_dimensions into strict dims from rag.embedding_config where singleton;
 execute format('create table rag.chunks (id uuid primary key, source_id uuid not null references rag.sources(id) on delete restrict, topic_key text not null, chunk_text text not null, chunk_hash text, embedding extensions.vector(%s) not null)', dims);
end $$;
