-- SPDX-License-Identifier: Apache-2.0
create index sources_family_idx on rag.sources(family_id,child_id);
create index assignments_user_idx on rag.user_assignments(family_id,user_id,child_id);
create index chunks_source_topic_idx on rag.chunks(source_id,topic_key);
-- Exact scan only: no approximate vector index. Index support depends on
-- pgvector version, vector type, dimension, and selected distance operator.
