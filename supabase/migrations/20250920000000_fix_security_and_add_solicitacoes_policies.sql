/*
          # [SECURITY & FEATURE ENHANCEMENT]
          Correção de vulnerabilidades de segurança e adição de políticas para o módulo de solicitações.

          ## Query Description: [Esta operação corrige a view 'dashboard_stats' para usar SECURITY INVOKER, define o search_path em funções para prevenir sequestro de caminho e adiciona políticas de segurança (RLS) para as tabelas 'arquivos' e 'solicitacoes', garantindo que os dados só possam ser acessados e manipulados pelos usuários corretos.]
          
          ## Metadata:
          - Schema-Category: ["Structural", "Security"]
          - Impact-Level: ["Medium"]
          - Requires-Backup: false
          - Reversible: false
          
          ## Structure Details:
          - Views: dashboard_stats (recriada)
          - Functions: handle_new_user, get_user_perfil (alteradas)
          - Tables: arquivos, solicitacoes (políticas RLS adicionadas)
          
          ## Security Implications:
          - RLS Status: [Enabled]
          - Policy Changes: [Yes]
          - Auth Requirements: [authenticated]
          
          ## Performance Impact:
          - Indexes: [No]
          - Triggers: [No]
          - Estimated Impact: [Baixo. A recriação da view e adição de políticas são operações rápidas.]
          */

-- 1. Recriar a view dashboard_stats com SECURITY INVOKER (padrão)
DROP VIEW IF EXISTS public.dashboard_stats;
CREATE VIEW public.dashboard_stats AS
SELECT
  (SELECT count(*) FROM public.usuarios) AS operadores_total,
  (SELECT count(*) FROM public.cameras WHERE ativa = true) AS cameras_ativas,
  (SELECT count(*) FROM public.diario_obra WHERE data = CURRENT_DATE) AS registros_hoje;

-- 2. Corrigir search_path em funções
ALTER FUNCTION public.handle_new_user() SET search_path = public;
ALTER FUNCTION public.get_user_perfil(user_id uuid) SET search_path = public;

-- 3. Adicionar políticas RLS para a tabela 'arquivos'
-- Habilita RLS se ainda não estiver
ALTER TABLE public.arquivos ENABLE ROW LEVEL SECURITY;
-- Remove políticas antigas para evitar duplicatas
DROP POLICY IF EXISTS "Permitir leitura para usuários autenticados" ON public.arquivos;
DROP POLICY IF EXISTS "Permitir inserção para usuários autenticados" ON public.arquivos;
-- Adiciona novas políticas
CREATE POLICY "Permitir leitura para usuários autenticados" ON public.arquivos
  FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Permitir inserção para usuários autenticados" ON public.arquivos
  FOR INSERT WITH CHECK (auth.role() = 'authenticated' AND uploaded_by = auth.uid());

-- 4. Adicionar políticas RLS para a tabela 'solicitacoes'
-- Habilita RLS se ainda não estiver
ALTER TABLE public.solicitacoes ENABLE ROW LEVEL SECURITY;
-- Remove políticas antigas para evitar duplicatas
DROP POLICY IF EXISTS "Permitir que usuários vejam suas próprias solicitações" ON public.solicitacoes;
DROP POLICY IF EXISTS "Permitir que admins e supervisores vejam todas as solicitações" ON public.solicitacoes;
DROP POLICY IF EXISTS "Permitir que usuários criem solicitações para si mesmos" ON public.solicitacoes;
DROP POLICY IF EXISTS "Permitir que admins e supervisores atualizem (aprovem/rejeitem) solicitações" ON public.solicitacoes;

-- Adiciona novas políticas
CREATE POLICY "Permitir que usuários vejam suas próprias solicitações" ON public.solicitacoes
  FOR SELECT USING (auth.uid() = solicitante_id);

CREATE POLICY "Permitir que admins e supervisores vejam todas as solicitações" ON public.solicitacoes
  FOR SELECT USING (get_user_perfil(auth.uid()) IN ('admin', 'supervisor'));

CREATE POLICY "Permitir que usuários criem solicitações para si mesmos" ON public.solicitacoes
  FOR INSERT WITH CHECK (auth.uid() = solicitante_id);

CREATE POLICY "Permitir que admins e supervisores atualizem (aprovem/rejeitem) solicitações" ON public.solicitacoes
  FOR UPDATE USING (get_user_perfil(auth.uid()) IN ('admin', 'supervisor'));
