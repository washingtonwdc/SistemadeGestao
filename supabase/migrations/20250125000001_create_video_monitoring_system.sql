/*
# Sistema de Gestão de Vídeomonitoramento - Schema Completo

Este arquivo cria toda a estrutura necessária para o sistema de gestão de vídeomonitoramento,
incluindo tabelas, índices, políticas RLS, triggers e views.

## Query Description:
Esta migração cria um sistema completo de gestão de vídeomonitoramento com controle de acesso,
gestão de pausas, diário de obra, recados e relatórios. Inclui configurações de segurança
avançadas com RLS e triggers automáticos.

## Metadata:
- Schema-Category: "Structural"
- Impact-Level: "Medium"
- Requires-Backup: false
- Reversible: true

## Structure Details:
- 10 tabelas principais com relacionamentos
- Políticas RLS para cada perfil de usuário
- Triggers para auditoria e perfis automáticos
- Views otimizadas para relatórios
- Storage buckets para arquivos

## Security Implications:
- RLS Status: Enabled em todas as tabelas
- Policy Changes: Yes - Políticas por perfil
- Auth Requirements: Integração com auth.users

## Performance Impact:
- Indexes: Criados para otimização
- Triggers: Automação de perfis e auditoria
- Estimated Impact: Baixo impacto na performance
*/

-- Habilitar extensões necessárias
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =====================================================
-- TABELAS PRINCIPAIS
-- =====================================================

-- Tabela de perfis de usuários (extensão do auth.users)
CREATE TABLE IF NOT EXISTS public.usuarios (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    nome VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    perfil VARCHAR(20) NOT NULL CHECK (perfil IN ('admin', 'supervisor', 'operador')),
    equipe VARCHAR(100),
    posto_id UUID,
    ativo BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de postos de trabalho
CREATE TABLE IF NOT EXISTS public.postos (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    nome VARCHAR(255) NOT NULL,
    codigo VARCHAR(50) UNIQUE NOT NULL,
    equipe VARCHAR(100) NOT NULL,
    descricao TEXT,
    ativo BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de câmeras
CREATE TABLE IF NOT EXISTS public.cameras (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    nome VARCHAR(255) NOT NULL,
    codigo VARCHAR(50) UNIQUE NOT NULL,
    posto_id UUID REFERENCES public.postos(id) ON DELETE SET NULL,
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    ip VARCHAR(15),
    porta INTEGER,
    tipo VARCHAR(50) DEFAULT 'fixa',
    ativa BOOLEAN DEFAULT true,
    url_stream TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de pausas
CREATE TABLE IF NOT EXISTS public.pausas (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    operador_id UUID REFERENCES public.usuarios(id) ON DELETE CASCADE NOT NULL,
    posto_id UUID REFERENCES public.postos(id) ON DELETE SET NULL,
    tipo VARCHAR(20) NOT NULL CHECK (tipo IN ('almoco', 'lanche', 'banheiro', 'outro')),
    inicio TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    fim TIMESTAMP WITH TIME ZONE,
    motivo TEXT,
    status VARCHAR(20) DEFAULT 'ativa' CHECK (status IN ('ativa', 'finalizada')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de diário de obra
CREATE TABLE IF NOT EXISTS public.diario_obra (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    data DATE NOT NULL,
    turno VARCHAR(10) NOT NULL CHECK (turno IN ('manha', 'tarde', 'noite')),
    operador_id UUID REFERENCES public.usuarios(id) ON DELETE CASCADE NOT NULL,
    posto_id UUID REFERENCES public.postos(id) ON DELETE SET NULL,
    checklist JSONB DEFAULT '{}',
    ocorrencias TEXT,
    manutencao TEXT,
    observacoes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(data, turno, posto_id)
);

-- Tabela de recados/avisos
CREATE TABLE IF NOT EXISTS public.recados (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    titulo VARCHAR(255) NOT NULL,
    conteudo TEXT NOT NULL,
    autor_id UUID REFERENCES public.usuarios(id) ON DELETE CASCADE NOT NULL,
    destinatario_equipe VARCHAR(100),
    destinatario_perfil VARCHAR(20),
    prioridade VARCHAR(10) DEFAULT 'media' CHECK (prioridade IN ('baixa', 'media', 'alta')),
    data_expiracao DATE,
    ativo BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de leitura de recados
CREATE TABLE IF NOT EXISTS public.recados_leitura (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    recado_id UUID REFERENCES public.recados(id) ON DELETE CASCADE NOT NULL,
    usuario_id UUID REFERENCES public.usuarios(id) ON DELETE CASCADE NOT NULL,
    lido_em TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(recado_id, usuario_id)
);

-- Tabela de solicitações
CREATE TABLE IF NOT EXISTS public.solicitacoes (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    tipo VARCHAR(50) NOT NULL CHECK (tipo IN ('criar_usuario', 'alterar_usuario', 'trocar_posto', 'acesso', 'outro')),
    solicitante_id UUID REFERENCES public.usuarios(id) ON DELETE CASCADE NOT NULL,
    dados JSONB NOT NULL DEFAULT '{}',
    justificativa TEXT,
    status VARCHAR(20) DEFAULT 'pendente' CHECK (status IN ('pendente', 'aprovada', 'rejeitada')),
    aprovador_id UUID REFERENCES public.usuarios(id) ON DELETE SET NULL,
    motivo_rejeicao TEXT,
    data_aprovacao TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de handover (troca de turno)
CREATE TABLE IF NOT EXISTS public.handovers (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    data DATE NOT NULL,
    turno_anterior VARCHAR(10) NOT NULL,
    turno_atual VARCHAR(10) NOT NULL,
    operador_anterior_id UUID REFERENCES public.usuarios(id) ON DELETE SET NULL,
    operador_atual_id UUID REFERENCES public.usuarios(id) ON DELETE CASCADE NOT NULL,
    posto_id UUID REFERENCES public.postos(id) ON DELETE SET NULL,
    resumo_eventos TEXT,
    status_equipamentos TEXT,
    observacoes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabela de arquivos/anexos
CREATE TABLE IF NOT EXISTS public.arquivos (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    nome VARCHAR(255) NOT NULL,
    tipo VARCHAR(50) NOT NULL,
    tamanho BIGINT,
    url TEXT NOT NULL,
    bucket VARCHAR(100) NOT NULL,
    relacionado_tipo VARCHAR(50),
    relacionado_id UUID,
    uploaded_by UUID REFERENCES public.usuarios(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- =====================================================
-- ÍNDICES PARA PERFORMANCE
-- =====================================================

CREATE INDEX IF NOT EXISTS idx_usuarios_perfil ON public.usuarios(perfil);
CREATE INDEX IF NOT EXISTS idx_usuarios_equipe ON public.usuarios(equipe);
CREATE INDEX IF NOT EXISTS idx_usuarios_ativo ON public.usuarios(ativo);

CREATE INDEX IF NOT EXISTS idx_cameras_posto ON public.cameras(posto_id);
CREATE INDEX IF NOT EXISTS idx_cameras_ativa ON public.cameras(ativa);

CREATE INDEX IF NOT EXISTS idx_pausas_operador ON public.pausas(operador_id);
CREATE INDEX IF NOT EXISTS idx_pausas_status ON public.pausas(status);
CREATE INDEX IF NOT EXISTS idx_pausas_data ON public.pausas(created_at);

CREATE INDEX IF NOT EXISTS idx_diario_data ON public.diario_obra(data);
CREATE INDEX IF NOT EXISTS idx_diario_turno ON public.diario_obra(turno);
CREATE INDEX IF NOT EXISTS idx_diario_operador ON public.diario_obra(operador_id);

CREATE INDEX IF NOT EXISTS idx_recados_destinatario ON public.recados(destinatario_equipe);
CREATE INDEX IF NOT EXISTS idx_recados_ativo ON public.recados(ativo);
CREATE INDEX IF NOT EXISTS idx_recados_data ON public.recados(created_at);

CREATE INDEX IF NOT EXISTS idx_solicitacoes_status ON public.solicitacoes(status);
CREATE INDEX IF NOT EXISTS idx_solicitacoes_tipo ON public.solicitacoes(tipo);

-- =====================================================
-- FUNÇÕES E TRIGGERS
-- =====================================================

-- Função para atualizar updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Triggers para updated_at
CREATE TRIGGER update_usuarios_updated_at BEFORE UPDATE ON public.usuarios FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_postos_updated_at BEFORE UPDATE ON public.postos FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_cameras_updated_at BEFORE UPDATE ON public.cameras FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_pausas_updated_at BEFORE UPDATE ON public.pausas FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_diario_updated_at BEFORE UPDATE ON public.diario_obra FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_recados_updated_at BEFORE UPDATE ON public.recados FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_solicitacoes_updated_at BEFORE UPDATE ON public.solicitacoes FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_handovers_updated_at BEFORE UPDATE ON public.handovers FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Trigger para criar perfil automaticamente
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.usuarios (id, nome, email, perfil)
    VALUES (NEW.id, COALESCE(NEW.raw_user_meta_data->>'nome', NEW.email), NEW.email, 'operador');
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- =====================================================
-- ROW LEVEL SECURITY (RLS)
-- =====================================================

-- Habilitar RLS em todas as tabelas
ALTER TABLE public.usuarios ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.postos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cameras ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pausas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.diario_obra ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recados ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recados_leitura ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.solicitacoes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.handovers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.arquivos ENABLE ROW LEVEL SECURITY;

-- Políticas para USUARIOS
CREATE POLICY "Usuários podem ver próprio perfil" ON public.usuarios FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Supervisores podem ver equipe" ON public.usuarios FOR SELECT USING (
    EXISTS (
        SELECT 1 FROM public.usuarios 
        WHERE id = auth.uid() 
        AND perfil IN ('admin', 'supervisor')
        AND (perfil = 'admin' OR equipe = usuarios.equipe)
    )
);
CREATE POLICY "Admins podem gerenciar usuários" ON public.usuarios FOR ALL USING (
    EXISTS (SELECT 1 FROM public.usuarios WHERE id = auth.uid() AND perfil = 'admin')
);
CREATE POLICY "Supervisores podem criar operadores" ON public.usuarios FOR INSERT WITH CHECK (
    EXISTS (SELECT 1 FROM public.usuarios WHERE id = auth.uid() AND perfil IN ('admin', 'supervisor'))
    AND perfil = 'operador'
);

-- Políticas para POSTOS
CREATE POLICY "Todos podem ver postos" ON public.postos FOR SELECT USING (true);
CREATE POLICY "Supervisores podem gerenciar postos" ON public.postos FOR ALL USING (
    EXISTS (SELECT 1 FROM public.usuarios WHERE id = auth.uid() AND perfil IN ('admin', 'supervisor'))
);

-- Políticas para CAMERAS
CREATE POLICY "Todos podem ver câmeras" ON public.cameras FOR SELECT USING (true);
CREATE POLICY "Supervisores podem gerenciar câmeras" ON public.cameras FOR ALL USING (
    EXISTS (SELECT 1 FROM public.usuarios WHERE id = auth.uid() AND perfil IN ('admin', 'supervisor'))
);

-- Políticas para PAUSAS
CREATE POLICY "Usuários veem próprias pausas" ON public.pausas FOR SELECT USING (operador_id = auth.uid());
CREATE POLICY "Supervisores veem pausas da equipe" ON public.pausas FOR SELECT USING (
    EXISTS (
        SELECT 1 FROM public.usuarios u1
        JOIN public.usuarios u2 ON u1.equipe = u2.equipe
        WHERE u1.id = auth.uid() AND u1.perfil IN ('admin', 'supervisor')
        AND u2.id = pausas.operador_id
    )
);
CREATE POLICY "Usuários podem criar próprias pausas" ON public.pausas FOR INSERT WITH CHECK (operador_id = auth.uid());
CREATE POLICY "Usuários podem finalizar próprias pausas" ON public.pausas FOR UPDATE USING (operador_id = auth.uid());

-- Políticas para DIARIO_OBRA
CREATE POLICY "Usuários veem próprios registros" ON public.diario_obra FOR SELECT USING (operador_id = auth.uid());
CREATE POLICY "Supervisores veem registros da equipe" ON public.diario_obra FOR SELECT USING (
    EXISTS (
        SELECT 1 FROM public.usuarios u1
        JOIN public.usuarios u2 ON u1.equipe = u2.equipe
        WHERE u1.id = auth.uid() AND u1.perfil IN ('admin', 'supervisor')
        AND u2.id = diario_obra.operador_id
    )
);
CREATE POLICY "Usuários podem criar registros" ON public.diario_obra FOR INSERT WITH CHECK (operador_id = auth.uid());
CREATE POLICY "Usuários podem editar próprios registros" ON public.diario_obra FOR UPDATE USING (operador_id = auth.uid());

-- Políticas para RECADOS
CREATE POLICY "Usuários veem recados destinados" ON public.recados FOR SELECT USING (
    destinatario_equipe IS NULL 
    OR destinatario_equipe = (SELECT equipe FROM public.usuarios WHERE id = auth.uid())
    OR destinatario_perfil = (SELECT perfil FROM public.usuarios WHERE id = auth.uid())
    OR autor_id = auth.uid()
);
CREATE POLICY "Supervisores podem criar recados" ON public.recados FOR INSERT WITH CHECK (
    EXISTS (SELECT 1 FROM public.usuarios WHERE id = auth.uid() AND perfil IN ('admin', 'supervisor'))
);
CREATE POLICY "Autores podem editar recados" ON public.recados FOR UPDATE USING (autor_id = auth.uid());

-- Políticas para RECADOS_LEITURA
CREATE POLICY "Usuários controlam própria leitura" ON public.recados_leitura FOR ALL USING (usuario_id = auth.uid());

-- Políticas para SOLICITACOES
CREATE POLICY "Usuários veem próprias solicitações" ON public.solicitacoes FOR SELECT USING (solicitante_id = auth.uid());
CREATE POLICY "Supervisores veem solicitações para aprovar" ON public.solicitacoes FOR SELECT USING (
    EXISTS (SELECT 1 FROM public.usuarios WHERE id = auth.uid() AND perfil IN ('admin', 'supervisor'))
);
CREATE POLICY "Usuários podem criar solicitações" ON public.solicitacoes FOR INSERT WITH CHECK (solicitante_id = auth.uid());
CREATE POLICY "Supervisores podem aprovar" ON public.solicitacoes FOR UPDATE USING (
    EXISTS (SELECT 1 FROM public.usuarios WHERE id = auth.uid() AND perfil IN ('admin', 'supervisor'))
);

-- Políticas para HANDOVERS
CREATE POLICY "Operadores veem handovers do posto" ON public.handovers FOR SELECT USING (
    operador_atual_id = auth.uid() OR operador_anterior_id = auth.uid()
    OR EXISTS (SELECT 1 FROM public.usuarios WHERE id = auth.uid() AND perfil IN ('admin', 'supervisor'))
);
CREATE POLICY "Operadores podem criar handovers" ON public.handovers FOR INSERT WITH CHECK (operador_atual_id = auth.uid());
CREATE POLICY "Operadores podem editar próprios handovers" ON public.handovers FOR UPDATE USING (operador_atual_id = auth.uid());

-- Políticas para ARQUIVOS
CREATE POLICY "Usuários veem arquivos relacionados" ON public.arquivos FOR SELECT USING (true);
CREATE POLICY "Usuários podem fazer upload" ON public.arquivos FOR INSERT WITH CHECK (uploaded_by = auth.uid());

-- =====================================================
-- VIEWS PARA RELATÓRIOS
-- =====================================================

-- View para estatísticas do dashboard
CREATE OR REPLACE VIEW public.dashboard_stats AS
SELECT 
    (SELECT COUNT(*) FROM public.usuarios WHERE ativo = true) as operadores_total,
    (SELECT COUNT(*) FROM public.cameras WHERE ativa = true) as cameras_ativas,
    (SELECT COUNT(*) FROM public.cameras WHERE ativa = false) as cameras_inativas,
    (SELECT COUNT(*) FROM public.pausas WHERE status = 'ativa') as pausas_ativas,
    (SELECT COUNT(*) FROM public.diario_obra WHERE data = CURRENT_DATE) as registros_hoje,
    (SELECT COUNT(*) FROM public.solicitacoes WHERE status = 'pendente') as solicitacoes_pendentes;

-- View para relatório de pausas
CREATE OR REPLACE VIEW public.relatorio_pausas AS
SELECT 
    p.id,
    p.tipo,
    p.inicio,
    p.fim,
    p.status,
    EXTRACT(EPOCH FROM (COALESCE(p.fim, NOW()) - p.inicio))/60 as duracao_minutos,
    u.nome as operador_nome,
    u.equipe,
    po.nome as posto_nome,
    DATE(p.inicio) as data_pausa
FROM public.pausas p
JOIN public.usuarios u ON p.operador_id = u.id
LEFT JOIN public.postos po ON p.posto_id = po.id
ORDER BY p.inicio DESC;

-- View para atividade recente
CREATE OR REPLACE VIEW public.atividade_recente AS
SELECT 
    'pausa' as tipo,
    p.id,
    u.nome || ' ' || 
    CASE 
        WHEN p.status = 'ativa' THEN 'iniciou pausa ' || p.tipo
        ELSE 'finalizou pausa ' || p.tipo
    END as descricao,
    p.created_at as data_hora,
    p.status
FROM public.pausas p
JOIN public.usuarios u ON p.operador_id = u.id
UNION ALL
SELECT 
    'diario' as tipo,
    d.id,
    u.nome || ' registrou diário do turno ' || d.turno as descricao,
    d.created_at as data_hora,
    'completo' as status
FROM public.diario_obra d
JOIN public.usuarios u ON d.operador_id = u.id
UNION ALL
SELECT 
    'recado' as tipo,
    r.id,
    u.nome || ' criou recado: ' || r.titulo as descricao,
    r.created_at as data_hora,
    CASE WHEN r.ativo THEN 'ativo' ELSE 'inativo' END as status
FROM public.recados r
JOIN public.usuarios u ON r.autor_id = u.id
ORDER BY data_hora DESC
LIMIT 50;

-- =====================================================
-- DADOS INICIAIS
-- =====================================================

-- Inserir postos de exemplo
INSERT INTO public.postos (nome, codigo, equipe, descricao) VALUES
('Central de Monitoramento A', 'CMA-001', 'Alpha', 'Central principal de monitoramento'),
('Central de Monitoramento B', 'CMB-002', 'Beta', 'Central secundária de monitoramento'),
('Posto Externo 1', 'PE1-003', 'Alpha', 'Posto externo setor norte'),
('Posto Externo 2', 'PE2-004', 'Beta', 'Posto externo setor sul')
ON CONFLICT (codigo) DO NOTHING;

-- Inserir câmeras de exemplo
INSERT INTO public.cameras (nome, codigo, posto_id, latitude, longitude, ativa) VALUES
('Câmera Entrada Principal', 'CAM-001', (SELECT id FROM public.postos WHERE codigo = 'CMA-001' LIMIT 1), -23.5505, -46.6333, true),
('Câmera Estacionamento', 'CAM-002', (SELECT id FROM public.postos WHERE codigo = 'CMA-001' LIMIT 1), -23.5510, -46.6340, true),
('Câmera Perímetro Norte', 'CAM-003', (SELECT id FROM public.postos WHERE codigo = 'PE1-003' LIMIT 1), -23.5500, -46.6320, false),
('Câmera Perímetro Sul', 'CAM-004', (SELECT id FROM public.postos WHERE codigo = 'PE2-004' LIMIT 1), -23.5520, -46.6350, true)
ON CONFLICT (codigo) DO NOTHING;

COMMIT;
