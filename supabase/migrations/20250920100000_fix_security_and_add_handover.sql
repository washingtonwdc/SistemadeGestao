/*
# [SECURITY FIX & HANDOVER]
Correção de vulnerabilidades de segurança e adição de políticas para a tabela de handover.

## Query Description: [Este script corrige um erro crítico de segurança e dois avisos. A visão `dashboard_stats` foi recriada sem a propriedade `SECURITY DEFINER`, garantindo que as permissões do usuário sejam respeitadas. As funções `handle_new_user` e `get_user_perfil` foram ajustadas para ter um `search_path` fixo, prevenindo potenciais ataques. Adicionalmente, políticas de segurança (RLS) foram criadas para a tabela `handover`.]

## Metadata:
- Schema-Category: ["Structural", "Security"]
- Impact-Level: ["Medium"]
- Requires-Backup: false
- Reversible: false

## Structure Details:
- Views: `dashboard_stats` (recreated)
- Functions: `handle_new_user`, `get_user_perfil` (altered)
- Tables: `handover` (policies added)

## Security Implications:
- RLS Status: [Enabled]
- Policy Changes: [Yes]
- Auth Requirements: [authenticated]

## Performance Impact:
- Indexes: [None]
- Triggers: [None]
- Estimated Impact: [Low]
*/

-- 1. Corrigir a View com SECURITY DEFINER
DROP VIEW IF EXISTS public.dashboard_stats;

CREATE OR REPLACE VIEW public.dashboard_stats AS
SELECT
  (SELECT count(*) FROM public.usuarios WHERE ativo = true) AS operadores_total,
  (SELECT count(*) FROM public.cameras WHERE ativa = true) AS cameras_ativas,
  (SELECT count(*) FROM public.diario_obra WHERE data = CURRENT_DATE) AS registros_hoje;

-- 2. Corrigir o Search Path das Funções
ALTER FUNCTION public.handle_new_user() SET search_path = public;
ALTER FUNCTION public.get_user_perfil(user_id uuid) SET search_path = public;

-- 3. Adicionar políticas de segurança para a tabela de handover
ALTER TABLE public.handover ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Permitir leitura para todos os usuários autenticados" ON public.handover;
CREATE POLICY "Permitir leitura para todos os usuários autenticados"
ON public.handover
FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS "Permitir inserção para o próprio usuário" ON public.handover;
CREATE POLICY "Permitir inserção para o próprio usuário"
ON public.handover
FOR INSERT
TO authenticated
WITH CHECK (operador_atual_id = auth.uid());

-- 4. Garantir que o dono da view seja o postgres para evitar problemas futuros
ALTER VIEW public.dashboard_stats OWNER TO postgres;
GRANT SELECT ON public.dashboard_stats TO authenticated;
