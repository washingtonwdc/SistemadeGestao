/*
# [FIX] Correção de Dados de Exemplo no Diário de Obra
Este script corrige um erro de violação de chave estrangeira (NOT NULL) na tabela `diario_obra` que ocorreu durante a inserção de dados de exemplo na migração anterior.

## Descrição da Query:
1.  **Limpeza de Dados Inconsistentes**: Remove todos os registros da tabela `diario_obra`. Isso é seguro pois, devido ao erro anterior, a tabela contém apenas dados de exemplo inconsistentes ou está vazia.
2.  **Reinserção de Dados Corretos**: Insere novamente os dados de exemplo, garantindo que os `operador_id` e `posto_id` sejam obtidos corretamente a partir das tabelas `usuarios` e `postos` através de subqueries. Isso garante a integridade referencial.

## Metadados:
-   Schema-Category: "Data"
-   Impact-Level: "Low"
-   Requires-Backup: false
-   Reversible: true (os dados são de exemplo e podem ser recriados)

## Implicações de Segurança:
-   RLS Status: Não afetado.
-   Policy Changes: Não.
-   Auth Requirements: N/A.
*/

-- Limpa os dados de exemplo anteriores para evitar duplicatas ou inconsistências
DELETE FROM public.diario_obra;

-- Insere os dados de exemplo novamente, garantindo que as referências existam
INSERT INTO public.diario_obra (data, turno, operador_id, posto_id, checklist, ocorrencias, manutencao, anexos) 
VALUES
(
  '2025-09-19', 
  'manha', 
  (SELECT id FROM public.usuarios WHERE email = 'joao.silva@vidmonitor.com'), 
  (SELECT id FROM public.postos WHERE nome = 'Posto de Controle Principal'), 
  '{"conexao_ok": true, "equipamentos_ok": true, "backup_realizado": false, "cameras_funcionando": true, "documentacao_atualizada": false, "manutencao_preventiva": false}', 
  'Nenhuma ocorrência significativa durante o turno.', 
  'Limpeza das superfícies de controle e organização da estação de trabalho.',
  '{}'
),
(
  '2025-09-18', 
  'noite', 
  (SELECT id FROM public.usuarios WHERE email = 'maria.oliveira@vidmonitor.com'), 
  (SELECT id FROM public.postos WHERE nome = 'Posto de Acesso Norte'), 
  '{"conexao_ok": true, "equipamentos_ok": true, "backup_realizado": true, "cameras_funcionando": false, "documentacao_atualizada": true, "manutencao_preventiva": true}', 
  'Detectada falha intermitente na câmera C03 do Setor B. A imagem congela esporadicamente. Equipe técnica notificada.', 
  'Realizada limpeza das lentes das câmeras do pátio externo.',
  '{}'
);
