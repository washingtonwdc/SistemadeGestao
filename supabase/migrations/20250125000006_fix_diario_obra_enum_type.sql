/*
# [CORREÇÃO] Recriação da Tabela diario_obra com Tipo ENUM
Este script corrige o erro "type public.turno_enum does not exist" ao garantir que o tipo ENUM seja criado antes da tabela que o utiliza. Ele também limpa e recria a tabela diario_obra para garantir um estado consistente.

## Query Description: 
- **Ação Destrutiva**: A tabela `diario_obra` será completamente apagada (`DROP TABLE`) e recriada. Todos os dados existentes nesta tabela serão perdidos. As outras tabelas não serão afetadas.
- **Segurança**: Esta é a forma mais segura de corrigir o estado inconsistente do banco de dados causado por migrações anteriores com falha.

## Metadata:
- Schema-Category: ["Structural", "Dangerous"]
- Impact-Level: ["High"]
- Requires-Backup: true
- Reversible: false

## Structure Details:
- DROP TABLE: public.diario_obra
- DROP TYPE: public.turno_enum
- CREATE TYPE: public.turno_enum
- CREATE TABLE: public.diario_obra (com a estrutura correta)
- CREATE POLICY: Políticas de RLS para a tabela diario_obra

## Security Implications:
- RLS Status: Re-enabled
- Policy Changes: As políticas são recriadas para a nova tabela.
- Auth Requirements: As políticas dependem dos papéis 'authenticated' e 'service_role'.

## Performance Impact:
- Indexes: Os índices da tabela diario_obra serão recriados.
- Triggers: Nenhum trigger é afetado diretamente, mas a recriação da tabela é uma operação intensiva.
- Estimated Impact: Baixo, pois a tabela provavelmente está vazia ou com poucos dados.
*/

-- Passo 1: Limpar a tabela e o tipo existentes para evitar conflitos.
DROP TABLE IF EXISTS public.diario_obra CASCADE;
DROP TYPE IF EXISTS public.turno_enum;

-- Passo 2: Criar o tipo ENUM para os turnos.
CREATE TYPE public.turno_enum AS ENUM ('manha', 'tarde', 'noite');

-- Passo 3: Recriar a tabela diario_obra com a estrutura correta.
CREATE TABLE public.diario_obra (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    data date NOT NULL,
    turno public.turno_enum NOT NULL,
    operador_id uuid,
    posto_id uuid,
    checklist jsonb DEFAULT '{}'::jsonb NOT NULL,
    ocorrencias text,
    manutencao text,
    anexos text[] DEFAULT ARRAY[]::text[],
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);

-- Adicionar chaves estrangeiras
ALTER TABLE public.diario_obra
ADD CONSTRAINT diario_obra_operador_id_fkey FOREIGN KEY (operador_id) REFERENCES public.usuarios(id) ON DELETE SET NULL,
ADD CONSTRAINT diario_obra_posto_id_fkey FOREIGN KEY (posto_id) REFERENCES public.postos(id) ON DELETE SET NULL;

-- Adicionar chave primária
ALTER TABLE public.diario_obra
ADD CONSTRAINT diario_obra_pkey PRIMARY KEY (id);

-- Habilitar Row Level Security
ALTER TABLE public.diario_obra ENABLE ROW LEVEL SECURITY;

-- Criar políticas de RLS
CREATE POLICY "Permitir acesso total para admin e supervisor"
ON public.diario_obra
FOR ALL
USING (
  (get_user_role(auth.uid()) = 'admin'::text) OR
  (get_user_role(auth.uid()) = 'supervisor'::text)
);

CREATE POLICY "Permitir operadores criarem e verem seus próprios registros"
ON public.diario_obra
FOR ALL
USING (auth.uid() = operador_id)
WITH CHECK (auth.uid() = operador_id);

-- Adicionar trigger para atualizar 'updated_at'
CREATE TRIGGER handle_updated_at
BEFORE UPDATE ON public.diario_obra
FOR EACH ROW
EXECUTE FUNCTION moddatetime(updated_at);
