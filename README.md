# Family Governed RAG — reference implementation

**Experimental, unverified scaffold. Not production-ready.** This repository has not been run against Supabase, pgvector, or pgTAP. CI has not been observed passing. Do not use for real data, deploy to a shared environment, or claim security/compliance guarantees without an independent review and successful end-to-end tests.

## Design
A validated Supabase JWT subject (`auth.uid()`) selects an active database user; family, role, account status and child assignments are read from database state. Source rows own governance. Chunk rows and metadata are projections and have no direct application-role access. All reads use a narrowly scoped, security-definer RPC that evaluates source eligibility before exact vector ranking. Parent policy changes affect later statement snapshots, not queries already running.

The reference policy deliberately fails closed for confidential, restricted and regulated sources. It requires an approved family/topic whitelist for **all** child-scoped sources; this is an interim conservative assumption, not a settled override model. Highest rank per topic wins among eligible chunks, before vector ranking; ties are ordered by similarity and chunk UUID. This is not a determination of legal precedence. Absent expiry is treated as no expiration; this is not a complete retention implementation.

## Run locally
1. Install Docker and the Supabase CLI. In this directory run `supabase start`.
2. Run `supabase test db`. Each test runs in a rolled-back transaction. CI uses the same commands.
3. Inspect the migrations and test output before use. Do not use the supplied fixtures outside tests.

The first migration bootstraps an example embedding model and **1536** dimensions. Deployment owners must change those values **before first migration** to match their embedding model and output, then rebuild from scratch. It is a schema deployment parameter, not a runtime setting. Configuration is immutable after creation; dimension/model changes require a reviewed migration and re-embedding/cutover. This scaffold creates no vector index and performs exact search. Model configuration and query vectors are not cryptographically tied.

## Security boundaries and gaps
- This is a security-definer RPC: review ownership, `search_path`, grants, tenant isolation, RLS behavior, and Supabase API exposure in your exact deployment. RLS denies direct application access; privileged owners, service-role keys, superusers, SQL editor and migration roles bypass these boundaries and must not be used by untrusted clients.
- `auth.uid()` depends on properly validated Supabase JWTs. Application users must not be able to set database roles or JWT settings directly; never expose raw SQL connections to untrusted users.
- RLS and the RPC protect only the described paths. Secure ingestion, writes, embedding generation, backups, logs, network, admin operations and downstream prompt construction separately. Chunk text and metadata remain untrusted and may contain prompt injection.
- A database snapshot can remain visible for an already-running statement; revocation does not retract returned data. Use short transactions and assess long-running sessions and downstream caches.
- The audit records only successful calls and returned IDs, not every denied or excluded candidate. Its insert rolls back if the transaction rolls back. Application roles cannot change it, but owners can: this is **not** tamper-evident or independently immutable audit evidence.
- Retention policies, source version lifecycle, full approval authority, override conflict semantics, embedding provenance, temporal races and deletion/holds need explicit specification and tests. No retention deletion is implemented.
- The demo excludes unknown classifications rather than assuming access. The visibility ordering and topic-wide precedence are examples requiring approval. No security or legal conclusion is implied by a passing test.

## License
Apache-2.0, copyright 2026 Arthit Pukhampuang. See LICENSE and NOTICE. Apache-2.0 contains a patent pending; review its implications with counsel before public release. This license applies to this repository, not automatically to other material.
