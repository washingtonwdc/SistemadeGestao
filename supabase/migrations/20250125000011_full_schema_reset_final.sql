/*
# [FULL SCHEMA RESET]
Este script irá apagar e reconstruir completamente o schema da aplicação para corrigir inconsistências.

## Query Description: [Este script é uma medida corretiva drástica para resolver erros de migração persistentes. Ele irá apagar todas as tabelas, tipos, funções e políticas de segurança da aplicação e recriá-las do zero. DADOS DE TESTE SERÃO PERDIDOS. Usuários cadastrados (auth.users) não serão afetados.]

## Metadata:
- Schema-Category: ["Dangerous", "Structural"]
- Impact-Level: ["High"]
- Requires-Backup: true
- Reversible: false

## Structure Details:
- Todas as tabelas da aplicação serão recriadas: usuarios, postos, cameras, pausas, diario_obra, recados, solicitacoes, arquivos.
- Todos os tipos (enums), funções e RLS policies serão recriados.

## Security Implications:
- RLS Status: Será reativado em todas as tabelas com políticas corretas.
- Policy Changes: Todas as políticas serão recriadas.
- Auth Requirements: O trigger de criação de perfil de usuário será recriado.

## Performance Impact:
- Indexes: Serão recriados.
- Triggers: Serão recriados.
- Estimated Impact: Nenhum impacto negativo de performance esperado após a execução.
*/

-- FASE 1: LIMPEZA COMPLETA (TEARDOWN)
-- Remove o trigger de criação de usuário para evitar bloqueios.
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

-- Remove todas as funções, visões e tabelas em cascata para limpar o schema.
DROP FUNCTION IF EXISTS public.handle_new_user() CASCADE;
DROP FUNCTION IF EXISTS public.get_user_perfil(uuid) CASCADE;
DROP VIEW IF EXISTS public.dashboard_stats;
DROP TABLE IF EXISTS public.solicitacoes CASCADE;
DROP TABLE IF EXISTS public.recados CASCADE;
DROP TABLE IF EXISTS public.diario_obra CASCADE;
DROP TABLE IF EXISTS public.pausas CASCADE;
DROP TABLE IF EXISTS public.cameras CASCADE;
DROP TABLE IF EXISTS public.postos CASCADE;
DROP TABLE IF EXISTS public.usuarios CASCADE;
DROP TABLE IF EXISTS public.arquivos CASCADE;

-- Remove todos os tipos customizados (ENUMs).
DROP TYPE IF EXISTS public.perfil_enum;
DROP TYPE IF EXISTS public.turno_enum;
DROP TYPE IF EXISTS public.pausa_tipo_enum;
DROP TYPE IF EXISTS public.pausa_status_enum;
DROP TYPE IF EXISTS public.prioridade_enum;
DROP TYPE IF EXISTS public.solicitacao_tipo_enum;
DROP TYPE IF EXISTS public.solicitacao_status_enum;


-- FASE 2: RECONSTRUÇÃO DO SCHEMA (SETUP)

-- Criação dos ENUMs
CREATE TYPE public.perfil_enum AS ENUM ('admin', 'supervisor', 'operador');
CREATE TYPE public.turno_enum AS ENUM ('manha', 'tarde', 'noite');
CREATE TYPE public.pausa_tipo_enum AS ENUM ('almoco', 'lanche', 'banheiro', 'outro');
CREATE TYPE public.pausa_status_enum AS ENUM ('ativa', 'finalizada');
CREATE TYPE public.prioridade_enum AS ENUM ('baixa', 'media', 'alta');
CREATE TYPE public.solicitacao_tipo_enum AS ENUM ('criar_usuario', 'alterar_usuario', 'trocar_posto', 'acesso');
CREATE TYPE public.solicitacao_status_enum AS ENUM ('pendente', 'aprovada', 'rejeitada');

-- Criação das Tabelas
-- Tabela de Usuários (Perfis)
CREATE TABLE public.usuarios (
    id uuid NOT NULL PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    nome text NOT NULL,
    perfil public.perfil_enum NOT NULL DEFAULT 'operador',
    equipe text,
    posto_id uuid,
    ativo boolean NOT NULL DEFAULT true,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.usuarios IS 'Tabela de perfis que estende a tabela auth.users.';

-- Tabela de Postos de Trabalho
CREATE TABLE public.postos (
    id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
    nome text NOT NULL,
    codigo text NOT NULL UNIQUE,
    equipe text NOT NULL,
    ativo boolean NOT NULL DEFAULT true,
    created_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.postos IS 'Postos de trabalho ou monitoramento.';

-- Adiciona a FK de posto_id em usuarios agora que postos existe
ALTER TABLE public.usuarios ADD CONSTRAINT fk_posto FOREIGN KEY (posto_id) REFERENCES public.postos(id);

-- Tabela de Câmeras
CREATE TABLE public.cameras (
    id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
    nome text NOT NULL,
    codigo text NOT NULL UNIQUE,
    latitude numeric,
    longitude numeric,
    ip text,
    porta integer,
    ativa boolean NOT NULL DEFAULT true,
    posto_id uuid NOT NULL REFERENCES public.postos(id),
    created_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.cameras IS 'Câmeras de monitoramento.';

-- Tabela de Pausas
CREATE TABLE public.pausas (
    id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
    operador_id uuid NOT NULL REFERENCES public.usuarios(id),
    posto_id uuid NOT NULL REFERENCES public.postos(id),
    tipo public.pausa_tipo_enum NOT NULL,
    inicio timestamptz NOT NULL DEFAULT now(),
    fim timestamptz,
    motivo text,
    status public.pausa_status_enum NOT NULL DEFAULT 'ativa',
    created_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.pausas IS 'Registros de pausas dos operadores.';

-- Tabela do Diário de Obra
CREATE TABLE public.diario_obra (
    id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
    data date NOT NULL,
    turno public.turno_enum NOT NULL,
    operador_id uuid NOT NULL REFERENCES public.usuarios(id),
    posto_id uuid NOT NULL REFERENCES public.postos(id),
    checklist jsonb NOT NULL,
    ocorrencias text,
    manutencao text,
    anexos text[],
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.diario_obra IS 'Registros diários de operação.';

-- Tabela de Recados
CREATE TABLE public.recados (
    id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
    titulo text NOT NULL,
    conteudo text NOT NULL,
    autor_id uuid NOT NULL REFERENCES public.usuarios(id),
    destinatario_equipe text,
    prioridade public.prioridade_enum NOT NULL DEFAULT 'media',
    lido boolean NOT NULL DEFAULT false,
    created_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.recados IS 'Mural de recados e avisos.';

-- Tabela de Solicitações
CREATE TABLE public.solicitacoes (
    id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
    tipo public.solicitacao_tipo_enum NOT NULL,
    solicitante_id uuid NOT NULL REFERENCES public.usuarios(id),
    dados jsonb NOT NULL,
    status public.solicitacao_status_enum NOT NULL DEFAULT 'pendente',
    aprovador_id uuid REFERENCES public.usuarios(id),
    motivo_rejeicao text,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.solicitacoes IS 'Fluxo de solicitações internas.';

-- Tabela de Arquivos
CREATE TABLE public.arquivos (
    id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
    nome text NOT NULL,
    tipo text,
    tamanho integer,
    url text NOT NULL,
    bucket text NOT NULL,
    relacionado_id uuid,
    relacionado_tipo text,
    uploaded_by uuid REFERENCES public.usuarios(id),
    created_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.arquivos IS 'Registros de arquivos enviados para o Storage.';

-- FASE 3: FUNÇÕES E TRIGGERS

-- Função para obter o perfil do usuário (ESSENCIAL PARA RLS)
CREATE OR REPLACE FUNCTION public.get_user_perfil(user_id uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  user_perfil text;
BEGIN
  SELECT perfil INTO user_perfil FROM usuarios WHERE id = user_id;
  RETURN user_perfil;
END;
$$;
COMMENT ON FUNCTION public.get_user_perfil(uuid) IS 'Retorna o perfil de um usuário a partir de seu UUID.';

-- Função para criar um perfil de usuário automaticamente
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.usuarios (id, nome, perfil)
  VALUES (new.id, new.raw_user_meta_data->>'nome', 'operador');
  RETURN new;
END;
$$;
COMMENT ON FUNCTION public.handle_new_user() IS 'Cria um registro na tabela de usuários quando um novo usuário se cadastra.';

-- Trigger que chama a função handle_new_user
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();

-- FASE 4: POLÍTICAS DE SEGURANÇA (RLS)

-- Habilitar RLS em todas as tabelas
ALTER TABLE public.usuarios ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.postos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cameras ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pausas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.diario_obra ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recados ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.solicitacoes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.arquivos ENABLE ROW LEVEL SECURITY;

-- Políticas para 'usuarios'
CREATE POLICY "Usuários podem ver seus próprios perfis" ON public.usuarios FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Admins e supervisores podem ver todos os usuários" ON public.usuarios FOR SELECT USING (get_user_perfil(auth.uid()) IN ('admin', 'supervisor'));
CREATE POLICY "Usuários podem atualizar seus próprios perfis" ON public.usuarios FOR UPDATE USING (auth.uid() = id);
CREATE POLICY "Admins podem gerenciar todos os usuários" ON public.usuarios FOR ALL USING (get_user_perfil(auth.uid()) = 'admin');

-- Políticas para 'postos', 'cameras' (Leitura para todos, escrita para admins/supervisores)
CREATE POLICY "Todos podem ver postos e câmeras" ON public.postos FOR SELECT USING (true);
CREATE POLICY "Todos podem ver postos e câmeras" ON public.cameras FOR SELECT USING (true);
CREATE POLICY "Admins e supervisores podem gerenciar postos" ON public.postos FOR ALL USING (get_user_perfil(auth.uid()) IN ('admin', 'supervisor'));
CREATE POLICY "Admins e supervisores podem gerenciar câmeras" ON public.cameras FOR ALL USING (get_user_perfil(auth.uid()) IN ('admin', 'supervisor'));

-- Políticas para 'pausas'
CREATE POLICY "Operadores podem criar e ver suas próprias pausas" ON public.pausas FOR ALL USING (operador_id = auth.uid());
CREATE POLICY "Admins e supervisores podem ver todas as pausas" ON public.pausas FOR SELECT USING (get_user_perfil(auth.uid()) IN ('admin', 'supervisor'));

-- Políticas para 'diario_obra'
CREATE POLICY "Operadores podem criar e ver seus próprios registros" ON public.diario_obra FOR ALL USING (operador_id = auth.uid());
CREATE POLICY "Admins e supervisores podem ver todos os registros" ON public.diario_obra FOR SELECT USING (get_user_perfil(auth.uid()) IN ('admin', 'supervisor'));

-- Políticas para 'recados'
CREATE POLICY "Todos podem ver recados gerais ou para sua equipe" ON public.recados FOR SELECT USING (destinatario_equipe IS NULL OR destinatario_equipe = (SELECT equipe FROM usuarios WHERE id = auth.uid()));
CREATE POLICY "Admins e supervisores podem criar recados" ON public.recados FOR INSERT WITH CHECK (get_user_perfil(auth.uid()) IN ('admin', 'supervisor'));

-- Políticas para 'solicitacoes'
CREATE POLICY "Usuários podem criar e ver suas próprias solicitações" ON public.solicitacoes FOR ALL USING (solicitante_id = auth.uid());
CREATE POLICY "Admins e supervisores podem ver e gerenciar todas as solicitações" ON public.solicitacoes FOR ALL USING (get_user_perfil(auth.uid()) IN ('admin', 'supervisor'));

-- Políticas para 'arquivos'
CREATE POLICY "Usuários autenticados podem gerenciar arquivos" ON public.arquivos FOR ALL USING (auth.role() = 'authenticated');


-- FASE 5: VIEWS E DADOS INICIAIS

-- View para o Dashboard (sem SECURITY DEFINER)
CREATE OR REPLACE VIEW public.dashboard_stats AS
SELECT
  (SELECT count(*) FROM public.usuarios WHERE ativo = true) AS operadores_total,
  (SELECT count(*) FROM public.cameras WHERE ativa = true) AS cameras_ativas,
  (SELECT count(*) FROM public.pausas WHERE status = 'ativa') AS pausas_ativas,
  (SELECT count(*) FROM public.diario_obra WHERE data = CURRENT_DATE) AS registros_hoje;

-- Dados Iniciais (Exemplo)
INSERT INTO public.postos (nome, codigo, equipe) VALUES
('Posto de Controle A', 'PCA', 'Equipe A'),
('Posto de Controle B', 'PCB', 'Equipe B')
ON CONFLICT (codigo) DO NOTHING;

INSERT INTO public.cameras (nome, codigo, latitude, longitude, posto_id)
SELECT 'Câmera Hall Entrada', 'CAM-001', -23.5505, -46.6333, id FROM public.postos WHERE codigo = 'PCA'
ON CONFLICT (codigo) DO NOTHING;

INSERT INTO public.cameras (nome, codigo, latitude, longitude, posto_id)
SELECT 'Câmera Pátio Externo', 'CAM-002', -23.5515, -46.6343, id FROM public.postos WHERE codigo = 'PCA'
ON CONFLICT (codigo) DO NOTHING;

INSERT INTO public.cameras (nome, codigo, latitude, longitude, posto_id)
SELECT 'Câmera Corredor B1', 'CAM-003', -23.5525, -46.6353, id FROM public.postos WHERE codigo = 'PCB'
ON CONFLICT (codigo) DO NOTHING;

-- Grant usage on view
GRANT SELECT ON public.dashboard_stats TO authenticated;
