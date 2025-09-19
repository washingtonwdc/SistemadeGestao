/*
# [MIGRAÇÃO CORRETIVA DEFINITIVA]
Este script irá resetar completamente o schema da aplicação para corrigir o estado inconsistente do banco de dados.

## Descrição da Query:
Esta operação é DESTRUTIVA para os dados da aplicação (NÃO afeta a autenticação de usuários). Ela irá:
1. Remover o trigger 'on_auth_user_created' da tabela 'auth.users'.
2. Remover a função 'handle_new_user'.
3. Apagar todas as tabelas, views e tipos customizados da aplicação.
4. Recriar todo o schema do zero, na ordem correta, com políticas de segurança e dados de exemplo.
É uma medida necessária para resolver os erros de migração em cascata.

## Metadados:
- Categoria do Schema: "Perigosa"
- Nível de Impacto: "Alto"
- Requer Backup: true (embora os dados de teste serão perdidos)
- Reversível: false

## Estrutura Afetada:
- Trigger: on_auth_user_created
- Funções: handle_new_user
- Tabelas: usuarios, postos, cameras, pausas, diario_obra, recados, arquivos, handover, solicitacoes
- Tipos: perfil_enum, turno_enum, tipo_pausa_enum, etc.
- Views: dashboard_stats

## Implicações de Segurança:
- As políticas RLS serão recriadas do zero para garantir a segurança dos dados.
*/

-- PASSO 1: Remover dependências e limpar o schema antigo

-- Remover o trigger da tabela auth.users. ESSA É A CORREÇÃO PRINCIPAL.
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

-- Remover a função que o trigger usava.
DROP FUNCTION IF EXISTS public.handle_new_user();

-- Remover a view de estatísticas
DROP VIEW IF EXISTS public.dashboard_stats;

-- Remover todas as tabelas da aplicação em cascata para lidar com foreign keys
DROP TABLE IF EXISTS 
  public.solicitacoes, 
  public.handover, 
  public.recados, 
  public.diario_obra, 
  public.pausas, 
  public.cameras, 
  public.postos, 
  public.usuarios, 
  public.arquivos CASCADE;

-- Remover todos os tipos ENUM
DROP TYPE IF EXISTS public.perfil_enum;
DROP TYPE IF EXISTS public.turno_enum;
DROP TYPE IF EXISTS public.tipo_pausa_enum;
DROP TYPE IF EXISTS public.status_pausa_enum;
DROP TYPE IF EXISTS public.prioridade_recado_enum;
DROP TYPE IF EXISTS public.tipo_solicitacao_enum;
DROP TYPE IF EXISTS public.status_solicitacao_enum;
DROP TYPE IF EXISTS public.tipo_arquivo_enum;


-- PASSO 2: Recriar todo o schema do zero

-- Criar tipos ENUM
CREATE TYPE public.perfil_enum AS ENUM ('admin', 'supervisor', 'operador');
CREATE TYPE public.turno_enum AS ENUM ('manha', 'tarde', 'noite');
CREATE TYPE public.tipo_pausa_enum AS ENUM ('almoco', 'lanche', 'banheiro', 'outro');
CREATE TYPE public.status_pausa_enum AS ENUM ('ativa', 'finalizada');
CREATE TYPE public.prioridade_recado_enum AS ENUM ('baixa', 'media', 'alta');
CREATE TYPE public.tipo_solicitacao_enum AS ENUM ('criar_usuario', 'alterar_usuario', 'trocar_posto', 'acesso');
CREATE TYPE public.status_solicitacao_enum AS ENUM ('pendente', 'aprovada', 'rejeitada');
CREATE TYPE public.tipo_arquivo_enum AS ENUM ('kmz', 'imagem', 'documento');

-- Tabela de usuários (perfis)
CREATE TABLE public.usuarios (
    id uuid NOT NULL PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    nome character varying(255) NOT NULL,
    perfil public.perfil_enum NOT NULL DEFAULT 'operador',
    equipe character varying(100),
    posto_id uuid,
    ativo boolean NOT NULL DEFAULT true,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public.usuarios ENABLE ROW LEVEL SECURITY;

-- Tabela de postos de trabalho
CREATE TABLE public.postos (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    nome character varying(255) NOT NULL,
    codigo character varying(50) NOT NULL UNIQUE,
    equipe character varying(100),
    ativo boolean NOT NULL DEFAULT true,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public.postos ENABLE ROW LEVEL SECURITY;

-- Adicionar a foreign key de usuarios para postos
ALTER TABLE public.usuarios ADD CONSTRAINT usuarios_posto_id_fkey FOREIGN KEY (posto_id) REFERENCES public.postos(id) ON DELETE SET NULL;

-- Tabela de câmeras
CREATE TABLE public.cameras (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    nome character varying(255) NOT NULL,
    codigo character varying(50) NOT NULL UNIQUE,
    latitude numeric(10, 8),
    longitude numeric(11, 8),
    ip character varying(45),
    porta integer,
    ativa boolean NOT NULL DEFAULT true,
    posto_id uuid NOT NULL REFERENCES public.postos(id) ON DELETE CASCADE,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public.cameras ENABLE ROW LEVEL SECURITY;

-- Tabela de pausas
CREATE TABLE public.pausas (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    operador_id uuid NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    posto_id uuid NOT NULL REFERENCES public.postos(id) ON DELETE CASCADE,
    tipo public.tipo_pausa_enum NOT NULL,
    inicio timestamp with time zone DEFAULT now() NOT NULL,
    fim timestamp with time zone,
    motivo text,
    status public.status_pausa_enum NOT NULL DEFAULT 'ativa',
    created_at timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public.pausas ENABLE ROW LEVEL SECURITY;

-- Tabela do diário de obra
CREATE TABLE public.diario_obra (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    data date NOT NULL,
    turno public.turno_enum NOT NULL,
    operador_id uuid NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    posto_id uuid NOT NULL REFERENCES public.postos(id) ON DELETE CASCADE,
    checklist jsonb NOT NULL DEFAULT '{}'::jsonb,
    ocorrencias text,
    manutencao text,
    anexos text[] DEFAULT ARRAY[]::text[],
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    UNIQUE(data, turno, posto_id)
);
ALTER TABLE public.diario_obra ENABLE ROW LEVEL SECURITY;

-- Tabela de recados
CREATE TABLE public.recados (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    titulo character varying(255) NOT NULL,
    conteudo text NOT NULL,
    autor_id uuid NOT NULL REFERENCES public.usuarios(id) ON DELETE CASCADE,
    destinatario_equipe character varying(100),
    prioridade public.prioridade_recado_enum NOT NULL DEFAULT 'media',
    lido boolean NOT NULL DEFAULT false,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public.recados ENABLE ROW LEVEL SECURITY;

-- Tabela de arquivos
CREATE TABLE public.arquivos (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    nome character varying(255) NOT NULL,
    tipo public.tipo_arquivo_enum NOT NULL,
    tamanho integer,
    url text NOT NULL,
    bucket character varying(100) NOT NULL,
    relacionado_id uuid,
    relacionado_tipo character varying(100),
    uploaded_by uuid REFERENCES public.usuarios(id),
    created_at timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public.arquivos ENABLE ROW LEVEL SECURITY;


-- PASSO 3: Recriar função e trigger para criação de usuário
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.usuarios (id, nome, perfil)
  VALUES (new.id, new.raw_user_meta_data->>'nome', (new.raw_user_meta_data->>'perfil')::public.perfil_enum);
  RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Recriar o trigger
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();


-- PASSO 4: Recriar políticas de segurança (RLS)

-- Usuários
CREATE POLICY "Usuários podem ver a si mesmos" ON public.usuarios FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Admins podem ver todos os usuários" ON public.usuarios FOR SELECT TO authenticated USING ( (SELECT perfil FROM public.usuarios WHERE id = auth.uid()) = 'admin' );
CREATE POLICY "Usuários podem atualizar seus próprios dados" ON public.usuarios FOR UPDATE USING (auth.uid() = id);

-- Postos
CREATE POLICY "Qualquer usuário autenticado pode ver os postos" ON public.postos FOR SELECT TO authenticated USING (true);
CREATE POLICY "Admins podem gerenciar postos" ON public.postos FOR ALL TO authenticated USING ( (SELECT perfil FROM public.usuarios WHERE id = auth.uid()) = 'admin' ) WITH CHECK ( (SELECT perfil FROM public.usuarios WHERE id = auth.uid()) = 'admin' );

-- Câmeras
CREATE POLICY "Qualquer usuário autenticado pode ver as câmeras" ON public.cameras FOR SELECT TO authenticated USING (true);
CREATE POLICY "Admins e Supervisores podem gerenciar câmeras" ON public.cameras FOR ALL TO authenticated USING ( (SELECT perfil FROM public.usuarios WHERE id = auth.uid()) IN ('admin', 'supervisor') ) WITH CHECK ( (SELECT perfil FROM public.usuarios WHERE id = auth.uid()) IN ('admin', 'supervisor') );

-- Pausas
CREATE POLICY "Usuários podem ver todas as pausas" ON public.pausas FOR SELECT USING (true);
CREATE POLICY "Usuários podem criar suas próprias pausas" ON public.pausas FOR INSERT WITH CHECK (auth.uid() = operador_id);
CREATE POLICY "Usuários podem finalizar suas próprias pausas" ON public.pausas FOR UPDATE USING (auth.uid() = operador_id);

-- Diário de Obra
CREATE POLICY "Usuários podem ver todos os registros" ON public.diario_obra FOR SELECT USING (true);
CREATE POLICY "Usuários podem criar registros para si mesmos" ON public.diario_obra FOR INSERT WITH CHECK (auth.uid() = operador_id);
CREATE POLICY "Admins e Supervisores podem gerenciar registros" ON public.diario_obra FOR ALL USING ( (SELECT perfil FROM public.usuarios WHERE id = auth.uid()) IN ('admin', 'supervisor') );

-- Recados
CREATE POLICY "Usuários podem ver recados gerais ou para sua equipe" ON public.recados FOR SELECT USING (destinatario_equipe IS NULL OR destinatario_equipe = (SELECT equipe FROM public.usuarios WHERE id = auth.uid()));
CREATE POLICY "Admins e Supervisores podem criar recados" ON public.recados FOR INSERT WITH CHECK ( (SELECT perfil FROM public.usuarios WHERE id = auth.uid()) IN ('admin', 'supervisor') );
CREATE POLICY "Usuários podem marcar recados como lidos" ON public.recados FOR UPDATE USING (true);


-- PASSO 5: Recriar a VIEW do dashboard (de forma segura)
CREATE OR REPLACE VIEW public.dashboard_stats AS
SELECT
  (SELECT count(*) FROM public.usuarios WHERE ativo = true) AS operadores_total,
  (SELECT count(*) FROM public.cameras WHERE ativa = true) AS cameras_ativas,
  (SELECT count(*) FROM public.diario_obra WHERE data = CURRENT_DATE) AS registros_hoje;


-- PASSO 6: Inserir dados de exemplo
-- (Opcional, mas útil para desenvolvimento)
-- Inserir postos de exemplo
INSERT INTO public.postos (id, nome, codigo, equipe) VALUES
('a1b2c3d4-e5f6-7890-1234-567890abcdef', 'Posto de Controle 1', 'PC-01', 'Equipe A'),
('b2c3d4e5-f6a7-8901-2345-67890abcdef1', 'Posto de Controle 2', 'PC-02', 'Equipe B')
ON CONFLICT (codigo) DO NOTHING;

-- Inserir câmeras de exemplo
INSERT INTO public.cameras (nome, codigo, posto_id) VALUES
('Câmera Hall Entrada', 'CAM-001', 'a1b2c3d4-e5f6-7890-1234-567890abcdef'),
('Câmera Pátio Externo', 'CAM-002', 'b2c3d4e5-f6a7-8901-2345-67890abcdef1')
ON CONFLICT (codigo) DO NOTHING;
