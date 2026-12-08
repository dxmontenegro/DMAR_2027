-- PLATAFORMA 2027
-- Cadastro inicial dos 12 recursos do sistema antigo.
-- Execute no SQL Editor do projeto Supabase Plataforma_2027.

-- 1) Acrescenta a coluna tipo sem apagar ou recriar a tabela.
ALTER TABLE public.itens_escola
ADD COLUMN IF NOT EXISTS tipo text;

-- 2) Importa os recursos mantendo nomes, tipos e ordem visual originais.
-- Se algum nome já existir, atualiza seus dados para corresponder ao inventário informado.
INSERT INTO public.itens_escola
    (nome, tipo, ordem_visual, inoperante, ativo)
VALUES
    ('Notebook LENOVO (Windows)',       'computador',  1, FALSE, TRUE),
    ('Notebook Ibyte (Ubuntu/Linux)',   'computador',  2, FALSE, TRUE),
    ('Kit Projetor 1',                  'projetor',    3, FALSE, TRUE),
    ('Kit Projetor 2',                  'projetor',    4, FALSE, TRUE),
    ('Kit Projetor 3',                  'projetor',    5, FALSE, TRUE),
    ('Kit Projetor 4',                  'projetor',    6, FALSE, TRUE),
    ('Kit Projetor 5',                  'projetor',    7, FALSE, TRUE),
    ('TV',                              'tv',          8, FALSE, TRUE),
    ('L.E.I. (Informática)',             'ambiente',    9, FALSE, TRUE),
    ('Lab. Ciências',                   'laboratorio',10, FALSE, TRUE),
    ('Biblioteca',                      'ambiente',   11, FALSE, TRUE),
    ('Caixa de som - STANER -1',        'computador', 12, FALSE, TRUE)
ON CONFLICT (nome) DO UPDATE
SET
    tipo = EXCLUDED.tipo,
    ordem_visual = EXCLUDED.ordem_visual,
    inoperante = EXCLUDED.inoperante,
    ativo = EXCLUDED.ativo,
    updated_at = NOW();

-- 3) Atualiza o cache do esquema para reconhecer a nova coluna.
NOTIFY pgrst, 'reload schema';

-- 4) Confirmação: deve retornar exatamente os 12 recursos, na ordem correta.
SELECT nome, tipo, ordem_visual, inoperante, ativo
FROM public.itens_escola
WHERE nome IN (
    'Notebook LENOVO (Windows)',
    'Notebook Ibyte (Ubuntu/Linux)',
    'Kit Projetor 1',
    'Kit Projetor 2',
    'Kit Projetor 3',
    'Kit Projetor 4',
    'Kit Projetor 5',
    'TV',
    'L.E.I. (Informática)',
    'Lab. Ciências',
    'Biblioteca',
    'Caixa de som - STANER -1'
)
ORDER BY ordem_visual;
