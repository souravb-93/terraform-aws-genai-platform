-- Run once per database as the master user, after the first apply (a migration job or psql
-- through a bastion or `aws ssm start-session` port forward). RDS ships pgvector; it is just off.
CREATE EXTENSION IF NOT EXISTS vector;

-- Check it worked: should return one row with the version.
SELECT extname, extversion FROM pg_extension WHERE extname = 'vector';

-- Example table with an HNSW index, matching what the pgvector-hybrid-rag repo creates.
-- CREATE TABLE documents (id text PRIMARY KEY, body text, embedding vector(384));
-- CREATE INDEX ON documents USING hnsw (embedding vector_cosine_ops);
