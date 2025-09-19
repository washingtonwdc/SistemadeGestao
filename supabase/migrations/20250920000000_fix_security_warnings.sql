/*
# [SECURITY] Fix Function Search Path Warnings
Este script corrige os avisos de segurança restantes, configurando explicitamente o 'search_path' para as funções do banco de dados. Isso evita potenciais vetores de ataque de sequestro de caminho de pesquisa.

## Query Description:
- A operação altera duas funções existentes ('get_user_perfil' e 'handle_new_user').
- Define o 'search_path' para 'public', garantindo que as funções procurem objetos apenas no schema público.
- Não há impacto nos dados existentes. A operação é segura e reversível.

## Metadata:
- Schema-Category: "Safe"
- Impact-Level: "Low"
- Requires-Backup: false
- Reversible: true

## Structure Details:
- Funções Afetadas: public.get_user_perfil, public.handle_new_user

## Security Implications:
- RLS Status: Sem alteração
- Policy Changes: Não
- Auth Requirements: N/A
- Mitiga os avisos de 'Function Search Path Mutable'.

## Performance Impact:
- Indexes: Sem alteração
- Triggers: Sem alteração
- Estimated Impact: Nenhum impacto de performance esperado.
*/

-- Corrige o aviso de segurança para a função get_user_perfil
ALTER FUNCTION public.get_user_perfil(user_id uuid)
SET search_path = public;

-- Corrige o aviso de segurança para a função handle_new_user
ALTER FUNCTION public.handle_new_user()
SET search_path = public;
