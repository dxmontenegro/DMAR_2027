-- =========================================================
-- EEMTI DRAGÃO DO MAR | PLATAFORMA 2027
-- Configuração dos Professores Diretores de Turma (PDT)
-- Execute no SQL Editor do projeto Plataforma_2027.
-- =========================================================

begin;

create table if not exists public.pdt_turmas_2027 (
    turma text primary key,
    pdt_nome text not null default '',
    updated_at timestamptz not null default now()
);

create or replace function public.atualizar_pdt_turmas_2027_updated_at()
returns trigger
language plpgsql
as $$
begin
    new.updated_at = now();
    return new;
end;
$$;

drop trigger if exists trg_pdt_turmas_2027_updated_at
    on public.pdt_turmas_2027;
create trigger trg_pdt_turmas_2027_updated_at
before update on public.pdt_turmas_2027
for each row
execute function public.atualizar_pdt_turmas_2027_updated_at();

alter table public.pdt_turmas_2027 enable row level security;

drop policy if exists "pdt_turmas_select_autenticados"
    on public.pdt_turmas_2027;
create policy "pdt_turmas_select_autenticados"
on public.pdt_turmas_2027
for select
to authenticated
using (true);

drop policy if exists "pdt_turmas_insert_admin"
    on public.pdt_turmas_2027;
create policy "pdt_turmas_insert_admin"
on public.pdt_turmas_2027
for insert
to authenticated
with check (
    exists (
        select 1 from public.perfis p
        where p.usuario_id = auth.uid()
          and p.nivel = 'admin'
    )
);

drop policy if exists "pdt_turmas_update_admin"
    on public.pdt_turmas_2027;
create policy "pdt_turmas_update_admin"
on public.pdt_turmas_2027
for update
to authenticated
using (
    exists (
        select 1 from public.perfis p
        where p.usuario_id = auth.uid()
          and p.nivel = 'admin'
    )
)
with check (
    exists (
        select 1 from public.perfis p
        where p.usuario_id = auth.uid()
          and p.nivel = 'admin'
    )
);

-- A gestão pode apagar uma configuração antiga, se necessário.
drop policy if exists "pdt_turmas_delete_admin"
    on public.pdt_turmas_2027;
create policy "pdt_turmas_delete_admin"
on public.pdt_turmas_2027
for delete
to authenticated
using (
    exists (
        select 1 from public.perfis p
        where p.usuario_id = auth.uid()
          and p.nivel = 'admin'
    )
);

commit;

select * from public.pdt_turmas_2027 order by turma;
