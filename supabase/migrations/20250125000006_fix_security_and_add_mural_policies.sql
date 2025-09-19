/*
# [Operation Name]
Drop Security Definer View

## Query Description:
This operation drops the 'dashboard_stats' view which was incorrectly defined with SECURITY DEFINER, causing a critical security vulnerability. It will be recreated safely in this script.

## Metadata:
- Schema-Category: "Dangerous"
- Impact-Level: "Medium"
- Requires-Backup: false
- Reversible: false
*/
DROP VIEW IF EXISTS public.dashboard_stats;

/*
# [Operation Name]
Recreate Dashboard Stats View

## Query Description:
This operation recreates the 'dashboard_stats' view using the default SECURITY INVOKER property. This ensures that queries to this view respect the Row Level Security policies of the user making the query, resolving the security vulnerability.

## Metadata:
- Schema-Category: "Structural"
- Impact-Level: "Low"
- Requires-Backup: false
- Reversible: true
*/
CREATE OR REPLACE VIEW public.dashboard_stats AS
SELECT
  (SELECT count(*) FROM public.usuarios) AS operadores_total,
  (SELECT count(*) FROM public.cameras WHERE ativa = true) AS cameras_ativas,
  (SELECT count(*) FROM public.diario_obra WHERE data = CURRENT_DATE) AS registros_hoje;

/*
# [Operation Name]
Secure Function Search Paths

## Query Description:
This operation updates the 'handle_new_user' and 'update_updated_at_column' functions to explicitly set the search_path. This mitigates a security risk where a malicious user could temporarily create objects (like tables or functions) in a public schema to trick the function into executing unintended code.

## Metadata:
- Schema-Category: "Security"
- Impact-Level: "Medium"
- Requires-Backup: false
- Reversible: true
*/
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.usuarios (id, email, nome, perfil)
  VALUES (new.id, new.email, new.raw_user_meta_data->>'nome', (new.raw_user_meta_data->>'perfil')::perfil_enum);
  return new;
END;
$$;

CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
   NEW.updated_at = now(); 
   RETURN NEW;
END;
$$;

-- Grant usage on the safe view
GRANT SELECT ON public.dashboard_stats TO authenticated;

/*
# [Operation Name]
Ensure RLS Policies

## Query Description:
This operation ensures that all tables with Row Level Security (RLS) enabled have appropriate policies. This resolves the 'RLS Enabled No Policy' advisory by defining access rules, preventing a state where RLS is on but no one can access the data.

## Metadata:
- Schema-Category: "Security"
- Impact-Level: "Low"
- Requires-Backup: false
- Reversible: true
*/
-- Policy for 'arquivos'
ALTER TABLE public.arquivos ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow authenticated users to manage their own files" ON public.arquivos;
CREATE POLICY "Allow authenticated users to manage their own files"
ON public.arquivos
FOR ALL
TO authenticated
USING (auth.uid() = uploaded_by);

-- Policy for 'handover'
ALTER TABLE public.handover ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow authenticated users to view handovers" ON public.handover;
CREATE POLICY "Allow authenticated users to view handovers"
ON public.handover
FOR SELECT
TO authenticated
USING (true);

-- Policies for 'recados'
DROP POLICY IF EXISTS "Allow admins and supervisors to manage all recados" ON public.recados;
CREATE POLICY "Allow admins and supervisors to manage all recados"
ON public.recados
FOR ALL
TO authenticated
USING (
  (get_user_perfil(auth.uid()) = 'admin'::perfil_enum) OR
  (get_user_perfil(auth.uid()) = 'supervisor'::perfil_enum)
);

DROP POLICY IF EXISTS "Allow operadores to view recados for their team or all" ON public.recados;
CREATE POLICY "Allow operadores to view recados for their team or all"
ON public.recados
FOR SELECT
TO authenticated
USING (
  destinatario_equipe IS NULL OR
  destinatario_equipe = get_user_equipe(auth.uid())
);
