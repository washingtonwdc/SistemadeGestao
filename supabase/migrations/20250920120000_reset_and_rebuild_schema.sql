/*
  # [MIGRAÇÃO CORRETIVA E RECONSTRUÇÃO DO SCHEMA]
  Este script resolve erros de migração acumulados, limpando o schema existente e recriando-o de forma consistente.

  ## Descrição da Query:
  - **Atenção:** Este script irá apagar (DROP) todas as tabelas, tipos e funções relacionadas à aplicação para garantir um estado limpo. Os dados existentes nessas tabelas serão perdidos. A tabela de usuários (auth.users) não será afetada.
  - Recria todos os tipos (enums), tabelas, e relacionamentos.
  - Implementa uma função `handle_new_user` para criar perfis de usuário automaticamente.
  - Reconfigura todas as políticas de segurança (RLS) de forma mais robusta.
  - Reinsere os dados de exemplo (seed).

  ## Metadados:
  - Schema-Category: "Dangerous"
  - Impact-Level: "High"
  - Requires-Backup: true
  - Reversible: false
*/

-- Iniciar uma transação
BEGIN;

-- 1. LIMPEZA DO SCHEMA EXISTENTE
DROP TABLE IF EXISTS public.handover CASCADE;
DROP TABLE IF EXISTS public.solicitacoes CASCADE;
DROP TABLE IF EXISTS public.recados CASCADE;
DROP TABLE IF EXISTS public.diario_obra CASCADE;
DROP TABLE IF EXISTS public.pausas CASCADE;
DROP TABLE IF EXISTS public.cameras CASCADE;
DROP TABLE IF EXISTS public.postos CASCADE;
DROP TABLE IF EXISTS public.usuarios CASCADE;
DROP TABLE IF EXISTS public.arquivos CASCADE;
DROP VIEW IF EXISTS public.dashboard_stats CASCADE;

DROP TYPE IF EXISTS public.perfil_enum CASCADE;
DROP TYPE IF EXISTS public.turno_enum CASCADE;
DROP TYPE IF EXISTS public.tipo_pausa_enum CASCADE;
DROP TYPE IF EXISTS public.status_pausa_enum CASCADE;
DROP TYPE IF EXISTS public.tipo_solicitacao_enum CASCADE;
DROP TYPE IF EXISTS public.status_solicitacao_enum CASCADE;
DROP TYPE IF EXISTS public.prioridade_recado_enum CASCADE;
DROP TYPE IF EXISTS public.tipo_arquivo_enum CASCADE;

DROP FUNCTION IF EXISTS public.handle_new_user() CASCADE;
DROP FUNCTION IF EXISTS public.get_my_claim(text) CASCADE;
DROP FUNCTION IF EXISTS public.get_my_role() CASCADE;
DROP FUNCTION IF EXISTS public.get_current_user_role() CASCADE;

-- 2. CRIAÇÃO DOS TIPOS (ENUMS)
CREATE TYPE public.perfil_enum AS ENUM ('admin', 'supervisor', 'operador');
CREATE TYPE public.turno_enum AS ENUM ('manha', 'tarde', 'noite');
CREATE TYPE public.tipo_pausa_enum AS ENUM ('almoco', 'lanche', 'banheiro', 'outro');
CREATE TYPE public.status_pausa_enum AS ENUM ('ativa', 'finalizada');
CREATE TYPE public.tipo_solicitacao_enum AS ENUM ('criar_usuario', 'alterar_usuario', 'trocar_posto', 'acesso');
CREATE TYPE public.status_solicitacao_enum AS ENUM ('pendente', 'aprovada', 'rejeitada');
CREATE TYPE public.prioridade_recado_enum AS ENUM ('baixa', 'media', 'alta');
CREATE TYPE public.tipo_arquivo_enum AS ENUM ('kmz', 'imagem', 'documento', 'outro');

-- 3. CRIAÇÃO DAS TABELAS

-- Tabela de Postos de Trabalho
CREATE TABLE public.postos (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    nome text NOT NULL,
    codigo text NOT NULL UNIQUE,
    equipe text NOT NULL,
    ativo boolean NOT NULL DEFAULT true,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.postos IS 'Postos de trabalho ou monitoramento.';

-- Tabela de Usuários (Perfis)
CREATE TABLE public.usuarios (
    id uuid NOT NULL PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    nome text NOT NULL,
    email text NOT NULL UNIQUE,
    perfil public.perfil_enum NOT NULL DEFAULT 'operador',
    equipe text,
    posto_id uuid REFERENCES public.postos(id),
    ativo boolean NOT NULL DEFAULT true,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.usuarios IS 'Tabela de perfis para os usuários do sistema, estendendo auth.users.';

-- Tabela de Câmeras
CREATE TABLE public.cameras (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    nome text NOT NULL,
    codigo text NOT NULL UNIQUE,
    latitude numeric,
    longitude numeric,
    ip text,
    porta integer,
    ativa boolean NOT NULL DEFAULT true,
    posto_id uuid NOT NULL REFERENCES public.postos(id),
    created_at timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.cameras IS 'Câmeras de monitoramento e seus detalhes.';

-- Tabela de Pausas
CREATE TABLE public.pausas (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    operador_id uuid NOT NULL REFERENCES public.usuarios(id),
    posto_id uuid NOT NULL REFERENCES public.postos(id),
    tipo public.tipo_pausa_enum NOT NULL,
    inicio timestamp with time zone NOT NULL DEFAULT now(),
    fim timestamp with time zone,
    motivo text,
    status public.status_pausa_enum NOT NULL DEFAULT 'ativa',
    created_at timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.pausas IS 'Registros de pausas e intervalos dos operadores.';

-- Tabela Diário de Obra
CREATE TABLE public.diario_obra (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    data date NOT NULL,
    turno public.turno_enum NOT NULL,
    operador_id uuid NOT NULL REFERENCES public.usuarios(id),
    posto_id uuid NOT NULL REFERENCES public.postos(id),
    checklist jsonb NOT NULL,
    ocorrencias text,
    manutencao text,
    anexos text[],
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.diario_obra IS 'Registros diários das operações de cada turno.';

-- Tabela de Recados
CREATE TABLE public.recados (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    titulo text NOT NULL,
    conteudo text NOT NULL,
    autor_id uuid NOT NULL REFERENCES public.usuarios(id),
    destinatario_equipe text,
    prioridade public.prioridade_recado_enum NOT NULL DEFAULT 'baixa',
    created_at timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.recados IS 'Mural de recados e avisos.';

-- Tabela de Solicitações
CREATE TABLE public.solicitacoes (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    tipo public.tipo_solicitacao_enum NOT NULL,
    solicitante_id uuid NOT NULL REFERENCES public.usuarios(id),
    dados jsonb NOT NULL,
    status public.status_solicitacao_enum NOT NULL DEFAULT 'pendente',
    aprovador_id uuid REFERENCES public.usuarios(id),
    motivo_rejeicao text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.solicitacoes IS 'Fluxo de solicitações internas (criação de usuário, etc).';

-- Tabela de Handover (Troca de Turno)
CREATE TABLE public.handover (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    data date NOT NULL,
    turno_anterior public.turno_enum NOT NULL,
    turno_atual public.turno_enum NOT NULL,
    operador_anterior_id uuid NOT NULL REFERENCES public.usuarios(id),
    operador_atual_id uuid NOT NULL REFERENCES public.usuarios(id),
    posto_id uuid NOT NULL REFERENCES public.postos(id),
    resumo_eventos text,
    status_equipamentos text,
    observacoes text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.handover IS 'Registros de troca de turno (handover).';

-- Tabela de Arquivos
CREATE TABLE public.arquivos (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    nome text NOT NULL,
    tipo public.tipo_arquivo_enum NOT NULL,
    tamanho bigint,
    url text NOT NULL,
    bucket text NOT NULL,
    relacionado_id uuid,
    relacionado_tipo text,
    uploaded_by uuid REFERENCES public.usuarios(id),
    created_at timestamp with time zone DEFAULT now() NOT NULL
);
COMMENT ON TABLE public.arquivos IS 'Gerenciamento de arquivos (KMZ, imagens de ocorrências, etc).';

-- 4. FUNÇÃO E TRIGGER PARA CRIAÇÃO AUTOMÁTICA DE PERFIL
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER SET search_path = public
AS $$
BEGIN
  INSERT INTO public.usuarios (id, nome, email)
  VALUES (new.id, new.raw_user_meta_data->>'nome', new.email);
  RETURN new;
END;
$$;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();

-- 5. HABILITAR RLS
ALTER TABLE public.usuarios ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.postos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cameras ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pausas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.diario_obra ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recados ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.solicitacoes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.handover ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.arquivos ENABLE ROW LEVEL SECURITY;

-- 6. CRIAR POLÍTICAS DE SEGURANÇA (RLS)
CREATE OR REPLACE FUNCTION public.get_current_user_role()
RETURNS text
LANGUAGE sql STABLE
AS $$
  SELECT perfil::text FROM public.usuarios WHERE id = auth.uid();
$$;

-- Políticas para 'usuarios'
CREATE POLICY "Permitir acesso total para admin" ON public.usuarios FOR ALL USING ((get_current_user_role() = 'admin'));
CREATE POLICY "Permitir acesso de leitura para supervisor" ON public.usuarios FOR SELECT USING ((get_current_user_role() = 'supervisor'));
CREATE POLICY "Permitir que usuários visualizem e atualizem seu próprio perfil" ON public.usuarios FOR ALL USING ((auth.uid() = id));

-- Políticas para 'postos' e 'cameras'
CREATE POLICY "Permitir acesso de leitura para todos autenticados" ON public.postos FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Permitir acesso total para admin em postos" ON public.postos FOR ALL USING ((get_current_user_role() = 'admin'));
CREATE POLICY "Permitir acesso de leitura para todos autenticados em cameras" ON public.cameras FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Permitir acesso total para admin e supervisor em cameras" ON public.cameras FOR ALL USING ((get_current_user_role() IN ('admin', 'supervisor')));

-- Políticas para 'pausas'
CREATE POLICY "Permitir acesso de leitura para admin e supervisor" ON public.pausas FOR SELECT USING ((get_current_user_role() IN ('admin', 'supervisor')));
CREATE POLICY "Permitir que operadores criem e vejam suas próprias pausas" ON public.pausas FOR ALL USING ((auth.uid() = operador_id));
CREATE POLICY "Permitir que operadores vejam pausas do seu posto" ON public.pausas FOR SELECT USING ((SELECT posto_id FROM public.usuarios WHERE id = auth.uid()) = posto_id);

-- Políticas para 'diario_obra'
CREATE POLICY "Permitir acesso de leitura para admin e supervisor" ON public.diario_obra FOR SELECT USING ((get_current_user_role() IN ('admin', 'supervisor')));
CREATE POLICY "Permitir que operadores criem e vejam seus próprios registros" ON public.diario_obra FOR ALL USING ((auth.uid() = operador_id));

-- Políticas para 'recados'
CREATE POLICY "Permitir acesso total para admin e supervisor" ON public.recados FOR ALL USING ((get_current_user_role() IN ('admin', 'supervisor')));
CREATE POLICY "Permitir que usuários vejam recados para sua equipe ou todos" ON public.recados FOR SELECT USING (destinatario_equipe IS NULL OR destinatario_equipe = (SELECT equipe FROM public.usuarios WHERE id = auth.uid()));
CREATE POLICY "Permitir que usuários criem recados" ON public.recados FOR INSERT WITH CHECK (auth.uid() = autor_id);

-- Políticas para 'arquivos'
CREATE POLICY "Permitir acesso total para admin e supervisor" ON public.arquivos FOR ALL USING ((get_current_user_role() IN ('admin', 'supervisor')));
CREATE POLICY "Permitir que usuários façam upload" ON public.arquivos FOR INSERT WITH CHECK (auth.uid() = uploaded_by);
CREATE POLICY "Permitir que usuários vejam seus próprios arquivos" ON public.arquivos FOR SELECT USING (auth.uid() = uploaded_by);

-- 7. VIEWS PARA DASHBOARD
CREATE OR REPLACE VIEW public.dashboard_stats AS
SELECT
  (SELECT count(*) FROM public.usuarios WHERE ativo = true) AS operadores_total,
  (SELECT count(*) FROM public.cameras WHERE ativa = true) AS cameras_ativas,
  (SELECT count(*) FROM public.diario_obra WHERE data = CURRENT_DATE) AS registros_hoje;

-- 8. INSERIR DADOS DE EXEMPLO (SEED)
-- Inserir Postos
INSERT INTO public.postos (id, nome, codigo, equipe) VALUES
('a1b2c3d4-e5f6-7890-1234-567890abcdef', 'Central de Monitoramento A', 'CMA-01', 'Equipe Alpha'),
('b2c3d4e5-f6a7-8901-2345-67890abcdef1', 'Posto Avançado B', 'PAB-02', 'Equipe Bravo');

-- Inserir Câmeras
INSERT INTO public.cameras (nome, codigo, latitude, longitude, ativa, posto_id) VALUES
('Câmera Hall Principal', 'CAM-HP-01', -23.5505, -46.6333, true, 'a1b2c3d4-e5f6-7890-1234-567890abcdef'),
('Câmera Pátio Externo', 'CAM-PE-02', -23.5515, -46.6343, true, 'a1b2c3d4-e5f6-7890-1234-567890abcdef'),
('Câmera Corredor Leste', 'CAM-CL-03', -23.5525, -46.6353, false, 'b2c3d4e5-f6a7-8901-2345-67890abcdef1');

-- Finalizar transação
COMMIT;
