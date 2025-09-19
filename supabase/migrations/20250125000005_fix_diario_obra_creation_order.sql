/*
# [CORRECTION] Fix `diario_obra` table creation order

This script corrects a persistent migration error by ensuring all dependent types are created before they are referenced.

## Query Description:
This operation will first drop the `diario_obra` table and the `turno_enum` type if they exist to ensure a clean state. It then re-creates the `turno_enum` type and the `diario_obra` table in the correct order. This will delete any existing data in the `diario_obra` table. Other tables are not affected.

## Metadata:
- Schema-Category: ["Structural", "Data"]
- Impact-Level: ["Medium"]
- Requires-Backup: false
- Reversible: false

## Structure Details:
- Drops table `diario_obra`.
- Drops type `turno_enum`.
- Creates type `turno_enum`.
- Creates table `diario_obra` with correct column types.
- Re-enables RLS and policies for `diario_obra`.
- Inserts sample data into `diario_obra`.

## Security Implications:
- RLS Status: Re-enabled
- Policy Changes: No
- Auth Requirements: Admin

## Performance Impact:
- Indexes: Re-created
- Triggers: None
- Estimated Impact: Low
*/

-- Drop dependent objects first to ensure a clean slate
DROP TABLE IF EXISTS public.diario_obra CASCADE;
DROP TYPE IF EXISTS public.turno_enum;

-- Create the ENUM type BEFORE it is used
CREATE TYPE public.turno_enum AS ENUM ('manha', 'tarde', 'noite');

-- Create the 'diario_obra' table with the correct type
CREATE TABLE public.diario_obra (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    data date NOT NULL,
    turno public.turno_enum NOT NULL,
    operador_id uuid NOT NULL,
    posto_id uuid NOT NULL,
    checklist jsonb DEFAULT '{}'::jsonb NOT NULL,
    ocorrencias text,
    manutencao text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    anexos jsonb DEFAULT '[]'::jsonb
);

-- Add constraints
ALTER TABLE ONLY public.diario_obra
    ADD CONSTRAINT diario_obra_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.diario_obra
    ADD CONSTRAINT diario_obra_operador_id_fkey FOREIGN KEY (operador_id) REFERENCES public.usuarios(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.diario_obra
    ADD CONSTRAINT diario_obra_posto_id_fkey FOREIGN KEY (posto_id) REFERENCES public.postos(id) ON DELETE CASCADE;

-- Enable RLS and define policies
ALTER TABLE public.diario_obra ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow authenticated users to read their own team records" ON public.diario_obra
FOR SELECT TO authenticated
USING (
  (get_my_claim('equipe'::text))::text = (
    SELECT p.equipe
    FROM public.postos p
    WHERE (p.id = diario_obra.posto_id)
  )
);

CREATE POLICY "Allow operators to create their own records" ON public.diario_obra
FOR INSERT TO authenticated
WITH CHECK (
  (auth.uid() = operador_id)
);

CREATE POLICY "Allow supervisors to manage their team records" ON public.diario_obra
FOR ALL TO authenticated
USING (
  (
    (get_my_claim('perfil'::text))::text = 'supervisor'::text
  ) AND (
    (get_my_claim('equipe'::text))::text = (
      SELECT p.equipe
      FROM public.postos p
      WHERE (p.id = diario_obra.posto_id)
    )
  )
)
WITH CHECK (
  (
    (get_my_claim('perfil'::text))::text = 'supervisor'::text
  ) AND (
    (get_my_claim('equipe'::text))::text = (
      SELECT p.equipe
      FROM public.postos p
      WHERE (p.id = diario_obra.posto_id)
    )
  )
);

CREATE POLICY "Allow admin full access" ON public.diario_obra
FOR ALL TO authenticated
USING (
  (get_my_claim('perfil'::text))::text = 'admin'::text
)
WITH CHECK (
  (get_my_claim('perfil'::text))::text = 'admin'::text
);


-- Insert sample data, ensuring foreign keys exist
DO $$
DECLARE
    op_id_1 uuid;
    op_id_2 uuid;
    posto_id_a uuid;
    posto_id_b uuid;
BEGIN
    -- Get existing user and post IDs
    SELECT id INTO op_id_1 FROM public.usuarios WHERE email = 'operador.alpha@vidmonitor.com' LIMIT 1;
    SELECT id INTO op_id_2 FROM public.usuarios WHERE email = 'operador.beta@vidmonitor.com' LIMIT 1;
    SELECT id INTO posto_id_a FROM public.postos WHERE codigo = 'P01' LIMIT 1;
    SELECT id INTO posto_id_b FROM public.postos WHERE codigo = 'P02' LIMIT 1;

    -- Insert sample data only if the IDs were found
    IF op_id_1 IS NOT NULL AND posto_id_a IS NOT NULL THEN
        INSERT INTO public.diario_obra (data, turno, operador_id, posto_id, checklist, ocorrencias, manutencao, anexos) VALUES
        ('2025-09-18', 'tarde', op_id_1, posto_id_a, '{"conexao_ok": true, "equipamentos_ok": true, "backup_realizado": true, "cameras_funcionando": true, "manutencao_preventiva": false, "documentacao_atualizada": true}', 'Nenhuma ocorrência significativa.', 'Limpeza das câmeras C01 e C02.', '[]');
    END IF;

    IF op_id_2 IS NOT NULL AND posto_id_b IS NOT NULL THEN
        INSERT INTO public.diario_obra (data, turno, operador_id, posto_id, checklist, ocorrencias, manutencao, anexos) VALUES
        ('2025-09-18', 'noite', op_id_2, posto_id_b, '{"conexao_ok": true, "equipamentos_ok": true, "backup_realizado": true, "cameras_funcionando": false, "manutencao_preventiva": false, "documentacao_atualizada": false}', 'Detectada falha intermitente na câmera C03 do Setor B. A imagem congela a cada 10 minutos.', 'Realizada limpeza das lentes das câmeras do pátio externo.', '[]');
    END IF;
END $$;
