/*
# [FULL SCHEMA RESET & REBUILD]
Este script irá apagar e reconstruir completamente o schema da aplicação para corrigir inconsistências.

## Query Description: [ATENÇÃO: Esta operação é destrutiva e irá apagar todos os dados das tabelas da aplicação (diario_obra, pausas, recados, etc.) para garantir um estado limpo e funcional. Os dados de autenticação de usuários serão preservados. Recomenda-se backup se houver dados importantes.]

## Metadata:
- Schema-Category: ["Dangerous", "Structural"]
- Impact-Level: ["High"]
- Requires-Backup: true
- Reversible: false

## Structure Details:
- Todas as tabelas, tipos, funções e views da aplicação serão recriados.

## Security Implications:
- RLS Status: [Enabled]
- Policy Changes: [Yes]
- Auth Requirements: [Admin]
*/

-- =================================================================
-- START: CLEANUP SCRIPT (DROPPING ALL OBJECTS)
-- =================================================================
-- Use CASCADE to handle dependencies and IF EXISTS to avoid errors.

-- 1. Drop trigger on auth.users
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

-- 2. Drop views
DROP VIEW IF EXISTS public.dashboard_stats;

-- 3. Drop tables (CASCADE will handle policies, constraints, etc.)
DROP TABLE IF EXISTS public.handover CASCADE;
DROP TABLE IF EXISTS public.solicitacoes CASCADE;
DROP TABLE IF EXISTS public.recados CASCADE;
DROP TABLE IF EXISTS public.diario_obra CASCADE;
DROP TABLE IF EXISTS public.pausas CASCADE;
DROP TABLE IF EXISTS public.cameras CASCADE;
DROP TABLE IF EXISTS public.postos CASCADE;
DROP TABLE IF EXISTS public.arquivos CASCADE;
DROP TABLE IF EXISTS public.usuarios CASCADE;

-- 4. Drop functions
DROP FUNCTION IF EXISTS public.handle_new_user();
DROP FUNCTION IF EXISTS public.get_user_perfil(uuid);

-- 5. Drop types (Enums)
DROP TYPE IF EXISTS public.perfil_enum;
DROP TYPE IF EXISTS public.pausa_tipo_enum;
DROP TYPE IF EXISTS public.pausa_status_enum;
DROP TYPE IF EXISTS public.turno_enum;
DROP TYPE IF EXISTS public.prioridade_enum;
DROP TYPE IF EXISTS public.solicitacao_tipo_enum;
DROP TYPE IF EXISTS public.solicitacao_status_enum;
DROP TYPE IF EXISTS public.arquivo_tipo_enum;

-- =================================================================
-- START: RECONSTRUCTION SCRIPT
-- =================================================================

-- 1. Create Enums
CREATE TYPE public.perfil_enum AS ENUM ('admin', 'supervisor', 'operador');
CREATE TYPE public.pausa_tipo_enum AS ENUM ('almoco', 'lanche', 'banheiro', 'outro');
CREATE TYPE public.pausa_status_enum AS ENUM ('ativa', 'finalizada');
CREATE TYPE public.turno_enum AS ENUM ('manha', 'tarde', 'noite');
CREATE TYPE public.prioridade_enum AS ENUM ('baixa', 'media', 'alta');
CREATE TYPE public.solicitacao_tipo_enum AS ENUM ('criar_usuario', 'alterar_usuario', 'trocar_posto', 'acesso');
CREATE TYPE public.solicitacao_status_enum AS ENUM ('pendente', 'aprovada', 'rejeitada');
CREATE TYPE public.arquivo_tipo_enum AS ENUM ('kmz', 'imagem', 'documento', 'outro');

-- 2. Create Tables
CREATE TABLE public.usuarios (
    id uuid NOT NULL PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    nome character varying NOT NULL,
    email character varying NOT NULL UNIQUE,
    perfil public.perfil_enum NOT NULL DEFAULT 'operador',
    equipe character varying,
    posto_id uuid,
    ativo boolean NOT NULL DEFAULT true,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.postos (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    nome character varying NOT NULL,
    codigo character varying UNIQUE NOT NULL,
    equipe character varying,
    ativo boolean NOT NULL DEFAULT true,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE public.usuarios ADD CONSTRAINT usuarios_posto_id_fkey FOREIGN KEY (posto_id) REFERENCES public.postos(id);

CREATE TABLE public.cameras (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    nome character varying NOT NULL,
    codigo character varying UNIQUE NOT NULL,
    latitude numeric,
    longitude numeric,
    ip character varying,
    porta integer,
    ativa boolean NOT NULL DEFAULT true,
    posto_id uuid NOT NULL REFERENCES public.postos(id),
    created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.pausas (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    operador_id uuid NOT NULL REFERENCES public.usuarios(id),
    posto_id uuid NOT NULL REFERENCES public.postos(id),
    tipo public.pausa_tipo_enum NOT NULL,
    inicio timestamp with time zone NOT NULL DEFAULT now(),
    fim timestamp with time zone,
    motivo text,
    status public.pausa_status_enum NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.diario_obra (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    data date NOT NULL,
    turno public.turno_enum NOT NULL,
    operador_id uuid NOT NULL REFERENCES public.usuarios(id),
    posto_id uuid NOT NULL REFERENCES public.postos(id),
    checklist jsonb,
    ocorrencias text,
    manutencao text,
    anexos text[],
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.recados (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    titulo character varying NOT NULL,
    conteudo text NOT NULL,
    autor_id uuid NOT NULL REFERENCES public.usuarios(id),
    destinatario_equipe character varying,
    prioridade public.prioridade_enum NOT NULL DEFAULT 'media',
    lido boolean NOT NULL DEFAULT false,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.solicitacoes (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    tipo public.solicitacao_tipo_enum NOT NULL,
    solicitante_id uuid NOT NULL REFERENCES public.usuarios(id),
    dados jsonb,
    status public.solicitacao_status_enum NOT NULL DEFAULT 'pendente',
    aprovador_id uuid REFERENCES public.usuarios(id),
    motivo_rejeicao text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.handover (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    data timestamptz NOT NULL,
    turno_anterior public.turno_enum NOT NULL,
    turno_atual public.turno_enum NOT NULL,
    operador_anterior_id uuid NOT NULL REFERENCES public.usuarios(id),
    operador_atual_id uuid NOT NULL REFERENCES public.usuarios(id),
    posto_id uuid NOT NULL REFERENCES public.postos(id),
    resumo_eventos text,
    status_equipamentos text,
    observacoes text,
    created_at timestamptz DEFAULT now() NOT NULL
);

CREATE TABLE public.arquivos (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    nome character varying NOT NULL,
    tipo public.arquivo_tipo_enum NOT NULL,
    tamanho bigint,
    url text NOT NULL,
    bucket text NOT NULL,
    relacionado_id uuid,
    relacionado_tipo character varying,
    uploaded_by uuid REFERENCES public.usuarios(id),
    created_at timestamp with time zone DEFAULT now() NOT NULL
);

-- 3. Create Functions and Triggers
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER SET search_path = public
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

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

CREATE OR REPLACE FUNCTION public.get_user_perfil(user_id uuid)
RETURNS public.perfil_enum
LANGUAGE sql
SECURITY DEFINER SET search_path = public
AS $$
  SELECT perfil FROM public.usuarios WHERE id = user_id;
$$;

-- 4. Create Views (SECURITY INVOKER to fix advisory)
CREATE OR REPLACE VIEW public.dashboard_stats WITH (security_invoker=true) AS
SELECT
  (SELECT COUNT(*) FROM public.usuarios) AS operadores_total,
  (SELECT COUNT(*) FROM public.cameras WHERE ativa = true) AS cameras_ativas,
  (SELECT COUNT(*) FROM public.diario_obra WHERE data = CURRENT_DATE) AS registros_hoje;

-- 5. Enable RLS and Create Policies
ALTER TABLE public.usuarios ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow users to see their own profile" ON public.usuarios FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Allow admin/supervisor to see all profiles" ON public.usuarios FOR SELECT USING (get_user_perfil(auth.uid()) IN ('admin', 'supervisor'));

ALTER TABLE public.postos ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow all authenticated users to see posts" ON public.postos FOR SELECT USING (auth.role() = 'authenticated');

ALTER TABLE public.cameras ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow all authenticated users to see cameras" ON public.cameras FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Allow admin/supervisor to manage cameras" ON public.cameras FOR ALL USING (get_user_perfil(auth.uid()) IN ('admin', 'supervisor'));

ALTER TABLE public.pausas ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow users to see and manage their own breaks" ON public.pausas FOR ALL USING (auth.uid() = operador_id);
CREATE POLICY "Allow admin/supervisor to see all breaks" ON public.pausas FOR SELECT USING (get_user_perfil(auth.uid()) IN ('admin', 'supervisor'));

ALTER TABLE public.diario_obra ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow users to see and manage their own daily logs" ON public.diario_obra FOR ALL USING (auth.uid() = operador_id);
CREATE POLICY "Allow admin/supervisor to see all daily logs" ON public.diario_obra FOR SELECT USING (get_user_perfil(auth.uid()) IN ('admin', 'supervisor'));

ALTER TABLE public.recados ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow users to see general or team-specific notices" ON public.recados FOR SELECT USING (
  destinatario_equipe IS NULL OR
  destinatario_equipe = (SELECT equipe FROM public.usuarios WHERE id = auth.uid())
);
CREATE POLICY "Allow admin/supervisor to manage notices" ON public.recados FOR ALL USING (get_user_perfil(auth.uid()) IN ('admin', 'supervisor'));

ALTER TABLE public.solicitacoes ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow users to see and manage their own requests" ON public.solicitacoes FOR ALL USING (auth.uid() = solicitante_id);
CREATE POLICY "Allow admin/supervisor to see all requests" ON public.solicitacoes FOR SELECT USING (get_user_perfil(auth.uid()) IN ('admin', 'supervisor'));
CREATE POLICY "Allow admin/supervisor to update requests" ON public.solicitacoes FOR UPDATE USING (get_user_perfil(auth.uid()) IN ('admin', 'supervisor'));

ALTER TABLE public.handover ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow authenticated users to view handovers" ON public.handover FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Allow users to create their own handovers" ON public.handover FOR INSERT WITH CHECK (auth.uid() = operador_atual_id);

ALTER TABLE public.arquivos ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Allow authenticated users to view files" ON public.arquivos FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Allow users to upload files" ON public.arquivos FOR INSERT WITH CHECK (auth.uid() = uploaded_by);

-- 6. Insert Seed Data
-- This part is intentionally left blank to ensure a clean slate.
-- You can add seed data via the application UI or a separate script.
