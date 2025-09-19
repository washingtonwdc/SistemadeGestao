/*
# [CORRECTION] Recreate diario_obra table
This script corrects a persistent migration error by dropping and recreating the 'diario_obra' table with the correct schema. This will delete all existing data in this specific table.

## Query Description:
- **WARNING: This operation will delete all data from the 'diario_obra' table.**
- It then recreates the table with the correct column structure, including the 'anexos' column which caused previous failures.
- Finally, it re-inserts the sample data correctly, ensuring all required fields like 'operador_id' have valid values by looking them up.

## Metadata:
- Schema-Category: "Dangerous"
- Impact-Level: "High"
- Requires-Backup: true
- Reversible: false

## Structure Details:
- Table Affected: public.diario_obra

## Security Implications:
- RLS Status: Re-enabled
- Policy Changes: Policies are reapplied to the new table.
- Auth Requirements: Admin privileges

## Performance Impact:
- Indexes: Recreated
- Triggers: None on this table
- Estimated Impact: Low, as it's a corrective script for a non-functional table.
*/

-- Drop the problematic table to ensure a clean state. The CASCADE will handle dependent objects.
DROP TABLE IF EXISTS public.diario_obra CASCADE;

-- Recreate the table with the correct schema
CREATE TABLE public.diario_obra (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    data date NOT NULL,
    turno public.turno_enum NOT NULL,
    operador_id uuid NOT NULL,
    posto_id uuid NOT NULL,
    checklist jsonb DEFAULT '{}'::jsonb NOT NULL,
    ocorrencias text,
    manutencao text,
    anexos jsonb[] DEFAULT ARRAY[]::jsonb[], -- This column was the source of the error
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT diario_obra_pkey PRIMARY KEY (id),
    CONSTRAINT diario_obra_operador_id_fkey FOREIGN KEY (operador_id) REFERENCES public.usuarios(id) ON DELETE SET NULL,
    CONSTRAINT diario_obra_posto_id_fkey FOREIGN KEY (posto_id) REFERENCES public.postos(id) ON DELETE SET NULL
);

-- Add comments to the columns for clarity
COMMENT ON COLUMN public.diario_obra.anexos IS 'Array of JSON objects for file attachments';

-- Re-apply RLS policies
ALTER TABLE public.diario_obra ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Permitir leitura para todos os autenticados" ON public.diario_obra
FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "Permitir inserção para o próprio usuário" ON public.diario_obra
FOR INSERT WITH CHECK (auth.uid() = operador_id);

CREATE POLICY "Permitir atualização para o próprio usuário ou supervisores" ON public.diario_obra
FOR UPDATE USING (
  (auth.uid() = operador_id) OR
  ((get_user_profile(auth.uid()))->>'perfil' IN ('admin', 'supervisor'))
);

CREATE POLICY "Permitir exclusão para admins ou supervisores" ON public.diario_obra
FOR DELETE USING (((get_user_profile(auth.uid()))->>'perfil' IN ('admin', 'supervisor')));


-- Insert sample data correctly, ensuring foreign keys exist before inserting.
-- This is more robust as it looks up the actual IDs instead of using static UUIDs.
INSERT INTO public.diario_obra (data, turno, operador_id, posto_id, checklist, ocorrencias, manutencao, anexos)
SELECT
  '2025-09-18',
  'noite',
  (SELECT id from public.usuarios WHERE email = 'operador@vidmonitor.com' LIMIT 1),
  (SELECT id from public.postos WHERE codigo = 'P01' LIMIT 1),
  '{ "conexao_ok": true, "equipamentos_ok": true, "backup_realizado": true, "cameras_funcionando": false, "documentacao_atualizada": true, "manutencao_preventiva": false }',
  'Detectada falha intermitente na câmera C03 do Setor B. A imagem congela a cada 5 minutos.',
  'Realizada limpeza das lentes das câmeras do pátio externo.',
  '[]'::jsonb[]
WHERE
  EXISTS (SELECT 1 FROM public.usuarios WHERE email = 'operador@vidmonitor.com') AND
  EXISTS (SELECT 1 FROM public.postos WHERE codigo = 'P01');

INSERT INTO public.diario_obra (data, turno, operador_id, posto_id, checklist, ocorrencias, manutencao, anexos)
SELECT
  '2025-09-19',
  'manha',
  (SELECT id from public.usuarios WHERE email = 'supervisor@vidmonitor.com' LIMIT 1),
  (SELECT id from public.postos WHERE codigo = 'P02' LIMIT 1),
  '{ "conexao_ok": true, "equipamentos_ok": true, "backup_realizado": true, "cameras_funcionando": true, "documentacao_atualizada": true, "manutencao_preventiva": true }',
  'Tudo operando normalmente.',
  'N/A',
  '[]'::jsonb[]
WHERE
  EXISTS (SELECT 1 FROM public.usuarios WHERE email = 'supervisor@vidmonitor.com') AND
  EXISTS (SELECT 1 FROM public.postos WHERE codigo = 'P02');
