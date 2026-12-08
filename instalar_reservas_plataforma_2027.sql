
-- PLATAFORMA 2027 | MÓDULO DE RESERVAS DE RECURSOS
-- Executar no projeto correto: fcwxitamnhdjzulfwsra
-- Não altera tabelas de alunos, perfis ou ocorrências.

create extension if not exists pgcrypto;

-- 1) Cadastro de equipamentos e ambientes
create table if not exists public.itens_escola (
    id uuid primary key default gen_random_uuid(),
    nome text not null unique,
    inoperante boolean not null default false,
    ordem_visual integer not null default 0,
    ativo boolean not null default true,
    observacoes text,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

-- 2) Reservas
create table if not exists public.reservas_recursos (
    id uuid primary key default gen_random_uuid(),
    item_id uuid not null references public.itens_escola(id) on delete restrict,
    professor_id uuid not null references auth.users(id) on delete restrict,
    nome_professor text not null,
    turma_local text not null,
    data_reserva date not null,
    tempo_aula integer not null check (tempo_aula between 1 and 13),
    turno text not null check (turno in ('integral','noturno')),
    created_at timestamptz not null default now(),
    constraint reservas_turno_tempo_chk check (
        (turno = 'integral' and tempo_aula between 1 and 9)
        or
        (turno = 'noturno' and tempo_aula between 10 and 13)
    )
);

-- Impede duas reservas do mesmo recurso/data/tempo.
create unique index if not exists reservas_recursos_slot_unico
on public.reservas_recursos (item_id, data_reserva, tempo_aula);

create index if not exists reservas_recursos_data_idx
on public.reservas_recursos (data_reserva);

create index if not exists reservas_recursos_professor_idx
on public.reservas_recursos (professor_id, data_reserva);

-- 3) Registros de uso, danos e ocorrências dos recursos
create table if not exists public.registros_uso (
    id uuid primary key default gen_random_uuid(),
    item_id uuid not null references public.itens_escola(id) on delete restrict,
    descricao text not null,
    professor_id uuid not null references auth.users(id) on delete restrict,
    nome_professor text not null,
    foto_url text,
    created_at timestamptz not null default now()
);

create index if not exists registros_uso_item_idx
on public.registros_uso (item_id, created_at desc);

-- 4) Atualização automática do updated_at
create or replace function public.atualizar_updated_at_reservas()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_itens_escola_updated_at on public.itens_escola;
create trigger trg_itens_escola_updated_at
before update on public.itens_escola
for each row execute function public.atualizar_updated_at_reservas();

-- 5) RLS
alter table public.itens_escola enable row level security;
alter table public.reservas_recursos enable row level security;
alter table public.registros_uso enable row level security;

-- Itens: todos os usuários autenticados consultam; somente admins gerenciam.
drop policy if exists "itens_escola_select_auth" on public.itens_escola;
create policy "itens_escola_select_auth"
on public.itens_escola for select to authenticated
using (true);

drop policy if exists "itens_escola_admin_insert" on public.itens_escola;
create policy "itens_escola_admin_insert"
on public.itens_escola for insert to authenticated
with check (exists (
  select 1 from public.perfis p
  where p.usuario_id = auth.uid() and p.nivel = 'admin'
));

drop policy if exists "itens_escola_admin_update" on public.itens_escola;
create policy "itens_escola_admin_update"
on public.itens_escola for update to authenticated
using (exists (
  select 1 from public.perfis p
  where p.usuario_id = auth.uid() and p.nivel = 'admin'
))
with check (exists (
  select 1 from public.perfis p
  where p.usuario_id = auth.uid() and p.nivel = 'admin'
));

drop policy if exists "itens_escola_admin_delete" on public.itens_escola;
create policy "itens_escola_admin_delete"
on public.itens_escola for delete to authenticated
using (exists (
  select 1 from public.perfis p
  where p.usuario_id = auth.uid() and p.nivel = 'admin'
));

-- Reservas: todos consultam; professor cria e cancela somente as próprias.
drop policy if exists "reservas_select_auth" on public.reservas_recursos;
create policy "reservas_select_auth"
on public.reservas_recursos for select to authenticated
using (true);

drop policy if exists "reservas_insert_own" on public.reservas_recursos;
create policy "reservas_insert_own"
on public.reservas_recursos for insert to authenticated
with check (professor_id = auth.uid());

drop policy if exists "reservas_delete_own_or_admin" on public.reservas_recursos;
create policy "reservas_delete_own_or_admin"
on public.reservas_recursos for delete to authenticated
using (
  professor_id = auth.uid()
  or exists (
    select 1 from public.perfis p
    where p.usuario_id = auth.uid() and p.nivel = 'admin'
  )
);

-- Registros de uso: todos consultam; cada professor registra o próprio.
drop policy if exists "registros_uso_select_auth" on public.registros_uso;
create policy "registros_uso_select_auth"
on public.registros_uso for select to authenticated
using (true);

drop policy if exists "registros_uso_insert_own" on public.registros_uso;
create policy "registros_uso_insert_own"
on public.registros_uso for insert to authenticated
with check (professor_id = auth.uid());

drop policy if exists "registros_uso_delete_admin" on public.registros_uso;
create policy "registros_uso_delete_admin"
on public.registros_uso for delete to authenticated
using (exists (
  select 1 from public.perfis p
  where p.usuario_id = auth.uid() and p.nivel = 'admin'
));

-- 6) Storage privado para fotografias de registros de uso
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'reservas-evidencias',
  'reservas-evidencias',
  false,
  5242880,
  array['image/jpeg','image/png','image/webp']
)
on conflict (id) do update
set public = false,
    file_size_limit = 5242880,
    allowed_mime_types = array['image/jpeg','image/png','image/webp'];

drop policy if exists "reservas_evidencias_select_auth" on storage.objects;
create policy "reservas_evidencias_select_auth"
on storage.objects for select to authenticated
using (bucket_id = 'reservas-evidencias');

drop policy if exists "reservas_evidencias_insert_auth" on storage.objects;
create policy "reservas_evidencias_insert_auth"
on storage.objects for insert to authenticated
with check (bucket_id = 'reservas-evidencias');

drop policy if exists "reservas_evidencias_delete_owner_or_admin" on storage.objects;
create policy "reservas_evidencias_delete_owner_or_admin"
on storage.objects for delete to authenticated
using (
  bucket_id = 'reservas-evidencias'
  and (
    owner_id = auth.uid()::text
    or exists (
      select 1 from public.perfis p
      where p.usuario_id = auth.uid() and p.nivel = 'admin'
    )
  )
);

-- 7) Recarregar cache da API
notify pgrst, 'reload schema';
