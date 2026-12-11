-- SPDX-License-Identifier: Apache-2.0
create table rag.chunk_metadata (
 chunk_id uuid primary key references rag.chunks(id) on delete cascade,
 token_count integer check (token_count >= 0), document_section text,
 section_order integer, page_number integer, language_code text, embedding_model text,
 embedding_version text, extraction_method text, semantic_tags text[], keywords text[],
 chunk_type text, source_offset_start integer, source_offset_end integer, metadata jsonb,
 check (source_offset_start is null or source_offset_end is null or source_offset_start <= source_offset_end)
);
create table rag.retrieval_logs (
 id bigint generated always as identity primary key, actor_id uuid not null,
 family_id uuid not null, requested_at timestamptz not null default statement_timestamp(),
 result_count integer not null, result_ids uuid[] not null
);
-- Operational append-only for application roles; owners/admins remain privileged.
