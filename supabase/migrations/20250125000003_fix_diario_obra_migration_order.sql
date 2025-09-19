/*
# [CORREÇÃO] Reestruturação da Migração do Diário de Obra

Corrige a ordem de criação da coluna `anexos` na tabela `diario_obra` para resolver o erro "column does not exist" durante a inserção de dados.

## Query Description: 
Esta operação reorganiza o script de migração anterior. Primeiro, garante que todas as colunas da tabela `diario_obra` existam e, em seguida, insere os dados de exemplo. Não há risco de perda de dados, pois a migração anterior falhou.

## Metadata:
- Schema-Category: ["Structural", "Data"]
- Impact-Level: ["Low"]
- Requires-Backup: false
- Reversible: true

## Structure Details:
- Tabela afetada: `public.diario_obra`
- Ação: Garante a existência da coluna `anexos` antes do `INSERT`.

## Security Implications:
- RLS Status: Mantido
- Policy Changes: Não
- Auth Requirements: `postgres` (admin)

## Performance Impact:
- Indexes: Nenhum
- Triggers: Nenhum
- Estimated Impact: Mínimo
*/

-- Garante que a coluna 'anexos' existe antes de qualquer outra operação
ALTER TABLE public.diario_obra
ADD COLUMN IF NOT EXISTS anexos jsonb DEFAULT '[]'::jsonb;

-- Insere dados de exemplo com a coluna 'anexos' já existindo
INSERT INTO public.diario_obra (data, turno, operador_id, posto_id, checklist, ocorrencias, manutencao, anexos) 
VALUES
(
  (now() - interval '1 day'), 
  'noite',
  (SELECT id FROM public.usuarios WHERE email = 'supervisor@vidmonitor.com'),
  (SELECT id FROM public.postos WHERE codigo = 'P01'),
  '{"equipamentos_ok": true, "conexao_ok": true, "cameras_funcionando": true, "backup_realizado": true, "manutencao_preventiva": false, "documentacao_atualizada": true}',
  'Detectada falha intermitente na câmera C03 do Setor B. A imagem congela por alguns segundos. Equipe técnica notificada.',
  'Realizada limpeza das lentes das câmeras do pátio externo.',
  '[]'::jsonb
),
(
  now(), 
  'manha',
  (SELECT id FROM public.usuarios WHERE email = 'operador1@vidmonitor.com'),
  (SELECT id FROM public.postos WHERE codigo = 'P02'),
  '{"equipamentos_ok": true, "conexao_ok": true, "cameras_funcionando": false, "backup_realizado": true, "manutencao_preventiva": true, "documentacao_atualizada": true}',
  'Câmera C05 (Setor C) offline desde as 08:30. Nenhuma imagem sendo recebida. Possível problema de energia ou cabo.',
  'N/A',
  '[]'::jsonb
);
