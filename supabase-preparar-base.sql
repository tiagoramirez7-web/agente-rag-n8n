-- Preparar Supabase para el RAG de la Preentrega 4 (Cohere embed-multilingual-v3.0 = 1024 dimensiones)
-- Correr UNA sola vez en Supabase > SQL Editor > New query > Run

create extension if not exists vector;

create table if not exists documents (
  id bigserial primary key,
  content text,
  metadata jsonb,
  embedding vector(1024)
);

create or replace function match_documents (
  query_embedding vector(1024),
  match_count int default null,
  filter jsonb default '{}'
) returns table (
  id bigint,
  content text,
  metadata jsonb,
  similarity float
)
language plpgsql
as $$
#variable_conflict use_column
begin
  return query
  select
    id,
    content,
    metadata,
    1 - (documents.embedding <=> query_embedding) as similarity
  from documents
  where metadata @> filter
  order by documents.embedding <=> query_embedding
  limit match_count;
end;
$$;

-- Permisos para que n8n (rol service_role) pueda leer y escribir.
-- Los proyectos nuevos de Supabase ya no los dan solos.
grant usage on schema public to service_role;
grant all on table public.documents to service_role;
grant usage, select on sequence public.documents_id_seq to service_role;
grant execute on function public.match_documents(vector, int, jsonb) to service_role;

-- Para vaciar la tabla y volver a cargar el documento (sin borrar la tabla ni la función):
-- delete from documents;
