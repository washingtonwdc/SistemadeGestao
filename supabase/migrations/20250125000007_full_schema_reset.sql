/*
# [FULL SCHEMA RESET]
Este script irá apagar completamente e reconstruir todo o schema da aplicação VidMonitor.
Esta é uma ação destrutiva para os dados de teste existentes, mas necessária para corrigir
o estado inconsistente do banco de dados causado por migrações anteriores falhas.
Os usuários em 'auth.users' não serão afetados.

## Query Description: Ação corretiva para resolver erros de migração em cascata.
- Impacto: Alto. Todos os dados nas tabelas da aplicação serão perdidos.
- Riscos: Perda de dados de teste.
- Precauções: Nenhuma, pois esta é uma correção para um ambiente de desenvolvimento quebrado.

## Metadata:
- Schema-Category: "Dangerous"
- Impact-Level: "High"
- Requires-Backup: false
- Reversible: false
*/

-- =================================================================
-- PASSO 1: DROP ALL EXISTING OBJECTS (em ordem de dependência reversa)
-- =================================================================
DROP VIEW IF EXISTS public.dashboard_stats;
DROP TABLE IF EXISTS public.handover CASCADE;
DROP TABLE IF EXISTS public.solicitacoes CASCADE;
DROP TABLE IF EXISTS public.recados CASCADE;
DROP TABLE IF EXISTS public.diario_obra CASCADE;
DROP TABLE IF EXISTS public.pausas CASCADE;
DROP TABLE IF EXISTS public.arquivos CASCADE;
DROP TABLE IF EXISTS public.cameras CASCADE;
DROP TABLE IF EXISTS public.postos CASCADE;
DROP TABLE IF EXISTS public.usuarios CASCADE;

DROP FUNCTION IF EXISTS public.handle_new_user();
DROP FUNCTION IF EXISTS public.get_user_perfil(uuid);

DROP TYPE IF EXISTS public.perfil_enum;
DROP TYPE IF EXISTS public.turno_enum;
DROP TYPE IF EXISTS public.pausa_tipo_enum;
DROP TYPE IF EXISTS public.solicitacao_tipo_enum;
DROP TYPE IF EXISTS public.solicitacao_status_enum;
DROP TYPE IF EXISTS public.prioridade_enum;


-- =================================================================
-- PASSO 2: CREATE ALL TYPES (ENUMS)
-- =================================================================
CREATE TYPE public.perfil_enum AS ENUM ('admin', 'supervisor', 'operador');
CREATE TYPE public.turno_enum AS ENUM ('manha', 'tarde', 'noite');
CREATE TYPE public.pausa_tipo_enum AS ENUM ('almoco', 'lanche', 'banheiro', 'outro');
CREATE TYPE public.solicitacao_tipo_enum AS ENUM ('criar_usuario', 'alterar_usuario', 'trocar_posto', 'acesso');
CREATE TYPE public.solicitacao_status_enum AS ENUM ('pendente', 'aprovada', 'rejeitada');
CREATE TYPE public.prioridade_enum AS ENUM ('baixa', 'media', 'alta');


-- =================================================================
-- PASSO 3: CREATE TABLES
-- =================================================================

-- Tabela de Usuários (perfis)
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
COMMENT ON TABLE public.usuarios IS 'Armazena perfis e metadados dos usuários, complementando auth.users.';

-- Tabela de Postos de Trabalho
CREATE TABLE public.postos (
    id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
    nome text NOT NULL,
    codigo text NOT NULL UNIQUE,
    equipe text,
    ativo boolean NOT NULL DEFAULT true,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.postos IS 'Postos de monitoramento onde os operadores trabalham.';

-- Adicionando a FK de usuarios para postos após a criação de postos
ALTER TABLE public.usuarios ADD CONSTRAINT fk_usuarios_posto_id FOREIGN KEY (posto_id) REFERENCES public.postos(id) ON DELETE SET NULL;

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
    posto_id uuid REFERENCES public.postos(id) ON DELETE SET NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.cameras IS 'Cadastro de todas as câmeras do sistema.';

-- Tabela de Pausas
CREATE TABLE public.pausas (
    id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
    operador_id uuid NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    posto_id uuid NOT NULL REFERENCES public.postos(id) ON DELETE CASCADE,
    tipo public.pausa_tipo_enum NOT NULL,
    inicio timestamptz NOT NULL DEFAULT now(),
    fim timestamptz,
    motivo text,
    status text NOT NULL DEFAULT 'ativa',
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.pausas IS 'Registros de pausas dos operadores.';

-- Tabela de Diário de Obra
CREATE TABLE public.diario_obra (
    id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
    data date NOT NULL,
    turno public.turno_enum NOT NULL,
    operador_id uuid NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    posto_id uuid NOT NULL REFERENCES public.postos(id) ON DELETE CASCADE,
    checklist jsonb NOT NULL,
    ocorrencias text,
    manutencao text,
    anexos text[],
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.diario_obra IS 'Registros diários das operações de cada turno.';

-- Tabela de Recados
CREATE TABLE public.recados (
    id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
    titulo text NOT NULL,
    conteudo text NOT NULL,
    autor_id uuid NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    destinatario_equipe text,
    prioridade public.prioridade_enum NOT NULL DEFAULT 'media',
    lido boolean NOT NULL DEFAULT false,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.recados IS 'Mural de recados e avisos para as equipes.';

-- Tabela de Arquivos (para KMZ, anexos, etc.)
CREATE TABLE public.arquivos (
    id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
    nome text NOT NULL,
    tipo text,
    tamanho bigint,
    url text NOT NULL,
    bucket text NOT NULL,
    relacionado_id uuid,
    relacionado_tipo text,
    uploaded_by uuid REFERENCES public.usuarios(id) ON DELETE SET NULL,
    created_at timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.arquivos IS 'Gerenciamento de arquivos enviados para o Storage.';


-- =================================================================
-- PASSO 4: CREATE FUNCTIONS AND TRIGGERS
-- =================================================================

-- Função para criar perfil de usuário automaticamente
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.usuarios (id, nome, email, perfil)
  VALUES (
    new.id,
    new.raw_user_meta_data->>'nome',
    new.email,
    (new.raw_user_meta_data->>'perfil')::public.perfil_enum
  );
  RETURN new;
END;
$$;
COMMENT ON FUNCTION public.handle_new_user() IS 'Cria um registro na tabela `usuarios` quando um novo usuário se cadastra em `auth.users`.';

-- Trigger para a função acima
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();


-- =================================================================
-- PASSO 5: ENABLE RLS AND CREATE POLICIES
-- =================================================================

-- Helper function to get user profile from JWT
CREATE OR REPLACE FUNCTION public.get_user_profile()
RETURNS TABLE (perfil public.perfil_enum, equipe text)
LANGUAGE sql
STABLE
AS $$
  SELECT perfil, equipe FROM public.usuarios WHERE id = auth.uid();
$$;
COMMENT ON FUNCTION public.get_user_profile() IS 'Retorna o perfil e a equipe do usuário autenticado.';

-- Habilitar RLS em todas as tabelas
ALTER TABLE public.usuarios ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.postos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cameras ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pausas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.diario_obra ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recados ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.arquivos ENABLE ROW LEVEL SECURITY;

-- Políticas para 'usuarios'
CREATE POLICY "Usuários podem ver seus próprios perfis" ON public.usuarios FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Admins e supervisores podem ver todos os usuários" ON public.usuarios FOR SELECT USING ((SELECT perfil FROM public.get_user_profile()) IN ('admin', 'supervisor'));
CREATE POLICY "Admins podem criar e atualizar usuários" ON public.usuarios FOR ALL USING ((SELECT perfil FROM public.get_user_profile()) = 'admin') WITH CHECK ((SELECT perfil FROM public.get_user_profile()) = 'admin');

-- Políticas para 'postos'
CREATE POLICY "Todos podem ver os postos" ON public.postos FOR SELECT USING (true);
CREATE POLICY "Admins podem gerenciar postos" ON public.postos FOR ALL USING ((SELECT perfil FROM public.get_user_profile()) = 'admin') WITH CHECK ((SELECT perfil FROM public.get_user_profile()) = 'admin');

-- Políticas para 'cameras'
CREATE POLICY "Todos podem ver as câmeras" ON public.cameras FOR SELECT USING (true);
CREATE POLICY "Admins e supervisores podem gerenciar câmeras" ON public.cameras FOR ALL USING ((SELECT perfil FROM public.get_user_profile()) IN ('admin', 'supervisor')) WITH CHECK ((SELECT perfil FROM public.get_user_profile()) IN ('admin', 'supervisor'));

-- Políticas para 'pausas'
CREATE POLICY "Usuários podem ver e gerenciar suas próprias pausas" ON public.pausas FOR ALL USING (auth.uid() = operador_id);
CREATE POLICY "Admins e supervisores podem ver todas as pausas" ON public.pausas FOR SELECT USING ((SELECT perfil FROM public.get_user_profile()) IN ('admin', 'supervisor'));

-- Políticas para 'diario_obra'
CREATE POLICY "Usuários podem ver e criar registros para si" ON public.diario_obra FOR ALL USING (auth.uid() = operador_id);
CREATE POLICY "Admins e supervisores podem ver todos os registros" ON public.diario_obra FOR SELECT USING ((SELECT perfil FROM public.get_user_profile()) IN ('admin', 'supervisor'));

-- Políticas para 'recados'
CREATE POLICY "Usuários podem ver recados gerais ou para sua equipe" ON public.recados FOR SELECT USING (destinatario_equipe IS NULL OR destinatario_equipe = (SELECT equipe FROM public.get_user_profile()));
CREATE POLICY "Admins e supervisores podem criar recados" ON public.recados FOR INSERT WITH CHECK ((SELECT perfil FROM public.get_user_profile()) IN ('admin', 'supervisor'));

-- Políticas para 'arquivos'
CREATE POLICY "Usuários podem ver arquivos" ON public.arquivos FOR SELECT USING (true);
CREATE POLICY "Usuários autenticados podem fazer upload" ON public.arquivos FOR INSERT WITH CHECK (auth.role() = 'authenticated');


-- =================================================================
-- PASSO 6: CREATE VIEWS
-- =================================================================

CREATE OR REPLACE VIEW public.dashboard_stats WITH (security_invoker=true) AS
SELECT
  (SELECT count(*) FROM public.usuarios WHERE ativo = true) AS operadores_total,
  (SELECT count(*) FROM public.cameras WHERE ativa = true) AS cameras_ativas,
  (SELECT count(*) FROM public.pausas WHERE status = 'ativa') AS pausas_ativas,
  (SELECT count(*) FROM public.diario_obra WHERE data = CURRENT_DATE) AS registros_hoje;
COMMENT ON VIEW public.dashboard_stats IS 'Visão para estatísticas rápidas do dashboard, com segurança do invocador.';


-- =================================================================
-- PASSO 7: INSERT SEED DATA
-- =================================================================

-- Inserir Postos
INSERT INTO public.postos (nome, codigo, equipe) VALUES
('Posto Central', 'PC-01', 'Equipe A'),
('Posto Norte', 'PN-02', 'Equipe B'),
('Posto Sul', 'PS-03', 'Equipe C');

-- Inserir Câmeras (associadas aos postos)
INSERT INTO public.cameras (nome, codigo, posto_id, ativa, latitude, longitude) VALUES
('Câmera Hall Principal', 'CAM-001', (SELECT id FROM public.postos WHERE codigo = 'PC-01'), true, -23.5505, -46.6333),
('Câmera Estacionamento A', 'CAM-002', (SELECT id FROM public.postos WHERE codigo = 'PC-01'), true, -23.5510, -46.6335),
('Câmera Portão Norte', 'CAM-003', (SELECT id FROM public.postos WHERE codigo = 'PN-02'), false, -23.5400, -46.6300),
('Câmera Almoxarifado', 'CAM-004', (SELECT id FROM public.postos WHERE codigo = 'PS-03'), true, -23.5600, -46.6400);

-- NOTA: Usuários são criados via Auth e trigger.
-- Para testes, crie usuários no painel do Supabase com os seguintes emails:
-- admin@vidmonitor.com (perfil: admin)
-- supervisor@vidmonitor.com (perfil: supervisor)
-- operador@vidmonitor.com (perfil: operador, equipe: Equipe A)
