-- =========================================================
-- EEMTI DRAGÃO DO MAR | PLATAFORMA 2027
-- Módulo: Conselho de Classe
-- Execute no SQL Editor do projeto Supabase Plataforma_2027.
-- =========================================================

begin;

create table if not exists public.conselho_classe (
    id uuid primary key default gen_random_uuid(),

    -- Vínculo estável com o cadastro oficial do estudante.
    aluno_id uuid not null
        references public.alunos(id) on delete cascade,

    -- Cópias descritivas para preservar o registro histórico.
    nome text not null,
    turma text not null,

    -- Um registro por aluno/turma/bimestre.
    bimestre text not null
        check (bimestre in ('1º', '2º', '3º', '4º')),

    -- Indicadores pedagógicos do modelo 2026.
    infrequente boolean not null default false,
    participacao boolean not null default false,
    atividades boolean not null default false,
    disciplina boolean not null default false,
    pdt_contato boolean not null default false,
    familia_contato boolean not null default false,

    -- ACL é um indicador anual; o sistema pode replicá-lo nos 4 bimestres.
    acl boolean not null default false,

    obs text,
    feedback text,

    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),

    constraint conselho_classe_aluno_turma_bimestre_unico
        unique (aluno_id, turma, bimestre)
);

create index if not exists idx_conselho_classe_turma
    on public.conselho_classe (turma);

create index if not exists idx_conselho_classe_aluno
    on public.conselho_classe (aluno_id);

create index if not exists idx_conselho_classe_bimestre
    on public.conselho_classe (bimestre);

-- Atualiza updated_at automaticamente.
create or replace function public.atualizar_conselho_classe_updated_at()
returns trigger
language plpgsql
as $$
begin
    new.updated_at = now();
    return new;
end;
$$;

drop trigger if exists trg_conselho_classe_updated_at
    on public.conselho_classe;

create trigger trg_conselho_classe_updated_at
before update on public.conselho_classe
for each row
execute function public.atualizar_conselho_classe_updated_at();

-- Segurança: todos os usuários autenticados podem consultar.
-- Somente os administradores da Plataforma 2027 podem alterar.
alter table public.conselho_classe enable row level security;

drop policy if exists "conselho_select_autenticados"
    on public.conselho_classe;
create policy "conselho_select_autenticados"
on public.conselho_classe
for select
to authenticated
using (true);

drop policy if exists "conselho_insert_admin"
    on public.conselho_classe;
create policy "conselho_insert_admin"
on public.conselho_classe
for insert
to authenticated
with check (
    exists (
        select 1
        from public.perfis p
        where p.usuario_id = auth.uid()
          and p.nivel = 'admin'
    )
);

drop policy if exists "conselho_update_admin"
    on public.conselho_classe;
create policy "conselho_update_admin"
on public.conselho_classe
for update
to authenticated
using (
    exists (
        select 1
        from public.perfis p
        where p.usuario_id = auth.uid()
          and p.nivel = 'admin'
    )
)
with check (
    exists (
        select 1
        from public.perfis p
        where p.usuario_id = auth.uid()
          and p.nivel = 'admin'
    )
);

drop policy if exists "conselho_delete_admin"
    on public.conselho_classe;
create policy "conselho_delete_admin"
on public.conselho_classe
for delete
to authenticated
using (
    exists (
        select 1
        from public.perfis p
        where p.usuario_id = auth.uid()
          and p.nivel = 'admin'
    )
);

-- Habilita atualização em tempo real, caso a publicação exista.
do $$
begin
    if exists (
        select 1
        from pg_publication
        where pubname = 'supabase_realtime'
    ) and not exists (
        select 1
        from pg_publication_tables
        where pubname = 'supabase_realtime'
          and schemaname = 'public'
          and tablename = 'conselho_classe'
    ) then
        alter publication supabase_realtime
            add table public.conselho_classe;
    end if;
end;
$$;

commit;

-- Verificação final:
select
    table_name
from information_schema.tables
where table_schema = 'public'
  and table_name = 'conselho_classe';
