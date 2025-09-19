/*
# Schema Completo para Sistema de Gestão de Vídeomonitoramento
Criação de todas as tabelas, relacionamentos, políticas RLS e triggers necessários para o sistema VidMonitor.

## Query Description: 
Esta migração cria a estrutura completa do banco de dados para gestão de vídeomonitoramento incluindo:
- Gestão de usuários com perfis (admin, supervisor, operador)
- Controle de pausas e intervalos
- Diário de obra com checklist e ocorrências
- Sistema de recados e chat por turno
- Fluxo de solicitações com aprovações
- Handover para troca de turno
- Storage para arquivos (KMZ, imagens, etc.)

## Metadata:
- Schema-Category: "Structural"
- Impact-Level: "High" 
- Requires-Backup: false
- Reversible: true

## Structure Details:
- 10 tabelas principais: usuarios, postos, cameras, pausas, diario_obra, recados, chat_turnos, solicitacoes, handovers, arquivos
- Relacionamentos via FK entre todas as entidades
- Políticas RLS para controle de acesso baseado em perfis
- Triggers para auditoria e automação

## Security Implications:
- RLS Status: Enabled em todas as tabelas
- Policy Changes: Yes - Políticas baseadas em perfis de usuário
- Auth Requirements: Integração com auth.users para autenticação

## Performance Impact:
- Indexes: Criados em colunas de consulta frequente
- Triggers: Triggers de auditoria para updated_at
- Estimated Impact: Baixo impacto, estrutura otimizada
*/

-- Habilitar extensões necessárias
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ========================================
-- ENUM TYPES
-- ========================================

-- Tipos de perfil de usuário
CREATE TYPE perfil_usuario AS ENUM ('admin', 'supervisor', 'operador');

-- Tipos de turno
CREATE TYPE tipo_turno AS ENUM ('manha', 'tarde', 'noite');

-- Tipos de pausa
CREATE TYPE tipo_pausa AS ENUM ('almoco', 'lanche', 'banheiro', 'outro');

-- Status de pausa
CREATE TYPE status_pausa AS ENUM ('ativa', 'finalizada', 'cancelada');

-- Prioridade de recados
CREATE TYPE prioridade_recado AS ENUM ('baixa', 'media', 'alta');

-- Tipos de solicitação
CREATE TYPE tipo_solicitacao AS ENUM ('criar_usuario', 'alterar_usuario', 'trocar_posto', 'acesso');

-- Status de solicitação
CREATE TYPE status_solicitacao AS ENUM ('pendente', 'aprovada', 'rejeitada');

-- ========================================
-- TABELAS PRINCIPAIS
-- ========================================

-- Tabela de usuários (perfis estendidos do auth.users)
CREATE TABLE public.usuarios (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    nome VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    perfil perfil_usuario NOT NULL DEFAULT 'operador',
    equipe VARCHAR(100),
    posto_id UUID,
    ativo BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de postos de trabalho
CREATE TABLE public.postos (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    nome VARCHAR(255) NOT NULL,
    codigo VARCHAR(50) UNIQUE NOT NULL,
    equipe VARCHAR(100) NOT NULL,
    descricao TEXT,
    ativo BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de câmeras
CREATE TABLE public.cameras (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    nome VARCHAR(255) NOT NULL,
    codigo VARCHAR(50) UNIQUE NOT NULL,
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    posto_id UUID REFERENCES public.postos(id),
    ativa BOOLEAN DEFAULT true,
    ip VARCHAR(45),
    porta INTEGER,
    modelo VARCHAR(100),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de pausas e intervalos
CREATE TABLE public.pausas (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    operador_id UUID REFERENCES public.usuarios(id) NOT NULL,
    posto_id UUID REFERENCES public.postos(id) NOT NULL,
    tipo tipo_pausa NOT NULL,
    inicio TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    fim TIMESTAMP WITH TIME ZONE,
    motivo TEXT,
    status status_pausa DEFAULT 'ativa',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de diário de obra
CREATE TABLE public.diario_obra (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    data DATE NOT NULL,
    turno tipo_turno NOT NULL,
    operador_id UUID REFERENCES public.usuarios(id) NOT NULL,
    posto_id UUID REFERENCES public.postos(id) NOT NULL,
    checklist JSONB DEFAULT '{}',
    ocorrencias TEXT,
    manutencao TEXT,
    observacoes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(data, turno, posto_id)
);

-- Tabela de recados/avisos
CREATE TABLE public.recados (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    titulo VARCHAR(255) NOT NULL,
    conteudo TEXT NOT NULL,
    autor_id UUID REFERENCES public.usuarios(id) NOT NULL,
    destinatario_equipe VARCHAR(100),
    prioridade prioridade_recado DEFAULT 'media',
    lido BOOLEAN DEFAULT false,
    ativo BOOLEAN DEFAULT true,
    data_expiracao DATE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de chat por turno
CREATE TABLE public.chat_turnos (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    data DATE NOT NULL,
    turno tipo_turno NOT NULL,
    operador_id UUID REFERENCES public.usuarios(id) NOT NULL,
    posto_id UUID REFERENCES public.postos(id) NOT NULL,
    mensagem TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de solicitações internas
CREATE TABLE public.solicitacoes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tipo tipo_solicitacao NOT NULL,
    solicitante_id UUID REFERENCES public.usuarios(id) NOT NULL,
    dados JSONB NOT NULL DEFAULT '{}',
    justificativa TEXT,
    status status_solicitacao DEFAULT 'pendente',
    aprovador_id UUID REFERENCES public.usuarios(id),
    motivo_rejeicao TEXT,
    data_aprovacao TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de handover (troca de turno)
CREATE TABLE public.handovers (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    data DATE NOT NULL,
    turno_anterior tipo_turno NOT NULL,
    turno_atual tipo_turno NOT NULL,
    operador_anterior_id UUID REFERENCES public.usuarios(id) NOT NULL,
    operador_atual_id UUID REFERENCES public.usuarios(id) NOT NULL,
    posto_id UUID REFERENCES public.postos(id) NOT NULL,
    resumo_eventos TEXT,
    status_equipamentos TEXT,
    observacoes TEXT,
    assinado_anterior BOOLEAN DEFAULT false,
    assinado_atual BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de arquivos/anexos
CREATE TABLE public.arquivos (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    nome VARCHAR(255) NOT NULL,
    tipo VARCHAR(100) NOT NULL,
    tamanho BIGINT,
    url TEXT NOT NULL,
    bucket VARCHAR(100) DEFAULT 'anexos',
    relacionado_tipo VARCHAR(50), -- 'diario_obra', 'recado', etc.
    relacionado_id UUID,
    uploaded_by UUID REFERENCES public.usuarios(id) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ========================================
-- FOREIGN KEYS ADICIONAIS
-- ========================================

ALTER TABLE public.usuarios ADD CONSTRAINT fk_usuarios_posto 
    FOREIGN KEY (posto_id) REFERENCES public.postos(id);

-- ========================================
-- INDEXES PARA PERFORMANCE
-- ========================================

-- Índices para consultas frequentes
CREATE INDEX idx_pausas_operador_data ON public.pausas(operador_id, created_at DESC);
CREATE INDEX idx_pausas_posto_data ON public.pausas(posto_id, created_at DESC);
CREATE INDEX idx_pausas_status ON public.pausas(status) WHERE status = 'ativa';

CREATE INDEX idx_diario_data_turno ON public.diario_obra(data, turno);
CREATE INDEX idx_diario_posto ON public.diario_obra(posto_id, data DESC);

CREATE INDEX idx_recados_equipe ON public.recados(destinatario_equipe) WHERE ativo = true;
CREATE INDEX idx_recados_ativo ON public.recados(ativo, created_at DESC);

CREATE INDEX idx_chat_data_turno ON public.chat_turnos(data, turno, posto_id);

CREATE INDEX idx_solicitacoes_status ON public.solicitacoes(status, created_at DESC);
CREATE INDEX idx_solicitacoes_solicitante ON public.solicitacoes(solicitante_id, created_at DESC);

CREATE INDEX idx_handovers_data_posto ON public.handovers(data, posto_id);

CREATE INDEX idx_arquivos_relacionado ON public.arquivos(relacionado_tipo, relacionado_id);

-- ========================================
-- TRIGGERS PARA UPDATED_AT
-- ========================================

-- Função para atualizar updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Aplicar trigger em todas as tabelas com updated_at
CREATE TRIGGER update_usuarios_updated_at BEFORE UPDATE ON public.usuarios 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_postos_updated_at BEFORE UPDATE ON public.postos 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_cameras_updated_at BEFORE UPDATE ON public.cameras 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_pausas_updated_at BEFORE UPDATE ON public.pausas 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_diario_obra_updated_at BEFORE UPDATE ON public.diario_obra 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_recados_updated_at BEFORE UPDATE ON public.recados 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_solicitacoes_updated_at BEFORE UPDATE ON public.solicitacoes 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_handovers_updated_at BEFORE UPDATE ON public.handovers 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ========================================
-- TRIGGER PARA CRIAÇÃO AUTOMÁTICA DE PERFIL
-- ========================================

-- Função para criar perfil automaticamente após registro
CREATE OR REPLACE FUNCTION create_user_profile()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.usuarios (id, nome, email, perfil)
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'nome', split_part(NEW.email, '@', 1)),
        NEW.email,
        COALESCE((NEW.raw_user_meta_data->>'perfil')::perfil_usuario, 'operador')
    );
    RETURN NEW;
END;
$$ language 'plpgsql' SECURITY DEFINER;

-- Trigger para criação automática de perfil
CREATE TRIGGER create_profile_trigger
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION create_user_profile();

-- ========================================
-- ROW LEVEL SECURITY (RLS)
-- ========================================

-- Habilitar RLS em todas as tabelas
ALTER TABLE public.usuarios ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.postos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cameras ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pausas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.diario_obra ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recados ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chat_turnos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.solicitacoes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.handovers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.arquivos ENABLE ROW LEVEL SECURITY;

-- ========================================
-- POLÍTICAS RLS
-- ========================================

-- USUARIOS: Admins veem todos, supervisores veem sua equipe, operadores veem só eles mesmos
CREATE POLICY "usuarios_admin_all" ON public.usuarios
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.perfil = 'admin'
        )
    );

CREATE POLICY "usuarios_supervisor_equipe" ON public.usuarios
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.perfil = 'supervisor' 
            AND u.equipe = usuarios.equipe
        )
    );

CREATE POLICY "usuarios_self" ON public.usuarios
    FOR ALL USING (id = auth.uid());

-- POSTOS: Admins e supervisores veem todos, operadores veem só o seu
CREATE POLICY "postos_admin_supervisor" ON public.postos
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.perfil IN ('admin', 'supervisor')
        )
    );

CREATE POLICY "postos_operador_proprio" ON public.postos
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.posto_id = postos.id
        )
    );

-- CAMERAS: Baseado no posto do usuário
CREATE POLICY "cameras_admin_supervisor" ON public.cameras
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.perfil IN ('admin', 'supervisor')
        )
    );

CREATE POLICY "cameras_operador_posto" ON public.cameras
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.posto_id = cameras.posto_id
        )
    );

-- PAUSAS: Próprias pausas + supervisores veem equipe + admins veem tudo
CREATE POLICY "pausas_proprias" ON public.pausas
    FOR ALL USING (operador_id = auth.uid());

CREATE POLICY "pausas_supervisor_equipe" ON public.pausas
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.usuarios u1
            JOIN public.usuarios u2 ON u1.equipe = u2.equipe
            WHERE u1.id = auth.uid() AND u1.perfil = 'supervisor' 
            AND u2.id = pausas.operador_id
        )
    );

CREATE POLICY "pausas_admin" ON public.pausas
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.perfil = 'admin'
        )
    );

-- DIARIO OBRA: Baseado no posto e perfil
CREATE POLICY "diario_proprio_posto" ON public.diario_obra
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.posto_id = diario_obra.posto_id
        ) OR
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.perfil IN ('admin', 'supervisor')
        )
    );

-- RECADOS: Por equipe + admins e supervisores veem tudo
CREATE POLICY "recados_destinatario" ON public.recados
    FOR SELECT USING (
        destinatario_equipe IS NULL OR
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.equipe = recados.destinatario_equipe
        ) OR
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.perfil IN ('admin', 'supervisor')
        )
    );

CREATE POLICY "recados_criar" ON public.recados
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.perfil IN ('admin', 'supervisor')
        )
    );

-- CHAT TURNOS: Por posto
CREATE POLICY "chat_posto" ON public.chat_turnos
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.posto_id = chat_turnos.posto_id
        ) OR
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.perfil IN ('admin', 'supervisor')
        )
    );

-- SOLICITACOES: Próprias + aprovadores
CREATE POLICY "solicitacoes_proprias" ON public.solicitacoes
    FOR ALL USING (solicitante_id = auth.uid());

CREATE POLICY "solicitacoes_aprovadores" ON public.solicitacoes
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.perfil IN ('admin', 'supervisor')
        )
    );

CREATE POLICY "solicitacoes_aprovar" ON public.solicitacoes
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.perfil IN ('admin', 'supervisor')
        )
    );

-- HANDOVERS: Por posto
CREATE POLICY "handovers_posto" ON public.handovers
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.posto_id = handovers.posto_id
        ) OR
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.perfil IN ('admin', 'supervisor')
        )
    );

-- ARQUIVOS: Próprios + relacionados
CREATE POLICY "arquivos_proprios" ON public.arquivos
    FOR ALL USING (uploaded_by = auth.uid());

CREATE POLICY "arquivos_admin_supervisor" ON public.arquivos
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.usuarios u 
            WHERE u.id = auth.uid() AND u.perfil IN ('admin', 'supervisor')
        )
    );

-- ========================================
-- STORAGE BUCKETS
-- ========================================

-- Bucket para anexos gerais
INSERT INTO storage.buckets (id, name, public) 
VALUES ('anexos', 'anexos', false);

-- Bucket para arquivos KMZ
INSERT INTO storage.buckets (id, name, public) 
VALUES ('mapas', 'mapas', false);

-- Políticas de storage
CREATE POLICY "anexos_authenticated" ON storage.objects FOR ALL 
TO authenticated USING (bucket_id = 'anexos');

CREATE POLICY "mapas_authenticated" ON storage.objects FOR ALL 
TO authenticated USING (bucket_id = 'mapas');

-- ========================================
-- DADOS INICIAIS
-- ========================================

-- Inserir postos de exemplo
INSERT INTO public.postos (nome, codigo, equipe, descricao) VALUES
('Posto Alpha', 'A1', 'Equipe A', 'Monitoramento setor norte'),
('Posto Beta', 'B2', 'Equipe B', 'Monitoramento setor sul'),
('Posto Gamma', 'C3', 'Equipe A', 'Monitoramento setor leste'),
('Posto Delta', 'D4', 'Equipe B', 'Monitoramento setor oeste');

-- ========================================
-- VIEWS PARA RELATÓRIOS
-- ========================================

-- View para estatísticas de pausas
CREATE VIEW public.estatisticas_pausas AS
SELECT 
    DATE(p.created_at) as data,
    p.tipo,
    u.equipe,
    COUNT(*) as total_pausas,
    AVG(EXTRACT(EPOCH FROM (p.fim - p.inicio))/60) as duracao_media_minutos
FROM public.pausas p
JOIN public.usuarios u ON p.operador_id = u.id
WHERE p.status = 'finalizada'
GROUP BY DATE(p.created_at), p.tipo, u.equipe
ORDER BY data DESC;

-- View para dashboard
CREATE VIEW public.dashboard_stats AS
SELECT 
    (SELECT COUNT(*) FROM public.usuarios WHERE ativo = true AND perfil = 'operador') as operadores_total,
    (SELECT COUNT(*) FROM public.cameras WHERE ativa = true) as cameras_ativas,
    (SELECT COUNT(*) FROM public.pausas WHERE status = 'ativa') as pausas_ativas,
    (SELECT COUNT(*) FROM public.diario_obra WHERE DATE(created_at) = CURRENT_DATE) as registros_hoje;

-- Comentário final
COMMENT ON SCHEMA public IS 'Schema completo para Sistema de Gestão de Vídeomonitoramento VidMonitor';
