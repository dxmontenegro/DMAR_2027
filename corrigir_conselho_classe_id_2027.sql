-- EEMTI DRAGÃO DO MAR | PLATAFORMA 2027
-- Corrige o valor padrão do identificador dos registros do Conselho.
-- Execute no SQL Editor do projeto Plataforma_2027.

begin;

create extension if not exists pgcrypto;

alter table public.conselho_classe
  alter column id set default gen_random_uuid();

commit;

-- Conferência: a coluna id deve apresentar gen_random_uuid() como padrão.
select column_name, data_type, column_default, is_nullable
from information_schema.columns
where table_schema = 'public'
  and table_name = 'conselho_classe'
  and column_name = 'id';
