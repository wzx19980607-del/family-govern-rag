-- SPDX-License-Identifier: Apache-2.0
-- Narrow SECURITY DEFINER interface. Database owners/admins are trusted.
create or replace function public.governed_retrieve(q extensions.vector, result_limit integer default 20)
returns table(chunk_id uuid, source_id uuid, topic_key text, chunk_text text,
              source_name text, version_no integer, authority_rank integer,
              document_section text, page_number integer, similarity double precision)
language plpgsql security definer set search_path = pg_catalog, extensions
as $$
declare dims integer;
begin
 if auth.uid() is null then raise exception 'unauthenticated' using errcode='42501'; end if;
 if result_limit is null or result_limit < 1 or result_limit > 100 then raise exception 'invalid result limit'; end if;
 select embedding_dimensions into strict dims from rag.embedding_config where singleton;
 if q is null or extensions.vector_dims(q) <> dims or extensions.vector_norm(q) = 0 then raise exception 'invalid query vector'; end if;
 if not exists (select 1 from rag.users u join rag.families f on f.id=u.family_id
                where u.auth_user_id=auth.uid() and u.status='active' and f.status='active') then
  raise exception 'inactive or unregistered identity' using errcode='42501';
 end if;
 -- Authorization, ranking, log insertion and returned content share ONE SQL
 -- statement snapshot. Revocations cannot affect an already-running snapshot.
 return query
 with principal as materialized (
  select u.id,u.family_id,u.role from rag.users u join rag.families f on f.id=u.family_id
  where u.auth_user_id=auth.uid() and u.status='active' and f.status='active'
 ), eligible as materialized (
  select c.id,c.source_id,c.topic_key,c.chunk_text,c.embedding,s.source_name,s.version_no,s.authority_rank,
         m.document_section,m.page_number
  from rag.chunks c join rag.sources s on s.id=c.source_id
  join principal p on p.family_id=s.family_id
  left join rag.chunk_metadata m on m.chunk_id=c.id
  where s.status='published' and s.approval_status='approved'
   and s.approved_by is not null and s.approved_at is not null and not s.legal_hold
   and (s.effective_from is null or s.effective_from <= statement_timestamp())
   and (s.effective_to is null or s.effective_to > statement_timestamp())
   and (s.expires_at is null or s.expires_at > statement_timestamp())
   and s.classification in ('public','internal')
   and case p.role when 'manager' then true when 'supervisor' then s.visibility in ('staff','supervisor') when 'staff' then s.visibility='staff' else false end
   and (s.child_id is null or exists (select 1 from rag.user_assignments ua where ua.family_id=p.family_id and ua.user_id=p.id and ua.child_id=s.child_id))
   and (s.child_id is null or exists (select 1 from rag.override_whitelist ow where ow.family_id=p.family_id and ow.topic_key=c.topic_key and ow.allowed and ow.approved_by is not null and ow.approved_at is not null))
 ), authoritative as materialized (
  select e.*, max(e.authority_rank) over (partition by e.topic_key) as max_rank from eligible e
 ), ranked as materialized (
  select a.id,a.source_id,a.topic_key,a.chunk_text,a.source_name,a.version_no,a.authority_rank,
         a.document_section,a.page_number, 1-(a.embedding operator(extensions.<=>) q) as sim
  from authoritative a where a.authority_rank=a.max_rank and extensions.vector_norm(a.embedding)>0
  order by a.embedding operator(extensions.<=>) q,a.id limit result_limit
 ), logged as (
  insert into rag.retrieval_logs(actor_id,family_id,result_count,result_ids)
  select p.id,p.family_id,(select count(*)::integer from ranked),
         coalesce((select array_agg(r.id order by r.sim desc,r.id) from ranked r),array[]::uuid[])
  from principal p returning id
 )
 select r.id,r.source_id,r.topic_key,r.chunk_text,r.source_name,r.version_no,r.authority_rank,
        r.document_section,r.page_number,r.sim from ranked r cross join logged order by r.sim desc,r.id;
end $$;
revoke all on function public.governed_retrieve(extensions.vector,integer) from public, anon, authenticated;
grant usage on schema extensions to authenticated;
grant execute on function public.governed_retrieve(extensions.vector,integer) to authenticated;
