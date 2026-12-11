-- SPDX-License-Identifier: Apache-2.0
create table rag.sources (
 id uuid primary key, family_id uuid not null references rag.families, child_id uuid,
 source_name text not null, version_no integer not null check (version_no > 0),
 authority_rank integer not null, visibility text not null check (visibility in ('staff','supervisor','manager')),
 classification text not null check (classification in ('public','internal','confidential','restricted','regulated')),
 status text not null check (status in ('draft','published','retired')),
 approval_status text not null check (approval_status in ('pending','approved','rejected')),
 approved_by uuid, approved_at timestamptz, effective_from timestamptz, effective_to timestamptz,
 expires_at timestamptz, legal_hold boolean not null default false,
 foreign key (family_id,child_id) references rag.children(family_id,id),
 foreign key (family_id,approved_by) references rag.users(family_id,id),
 check (effective_to is null or effective_from is null or effective_to > effective_from),
 check (status <> 'published' or (approval_status = 'approved' and approved_by is not null and approved_at is not null))
);
