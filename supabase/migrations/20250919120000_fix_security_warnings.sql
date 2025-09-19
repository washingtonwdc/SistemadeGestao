/*
# [SECURITY] Fix Function Search Path
Corrige avisos de segurança de "Function Search Path Mutable" definindo explicitamente o search_path para as funções.

## Query Description: 
Esta operação altera as funções `handle_new_user` e `get_user_perfil` para incluir `SET search_path = public`. Isso garante que as funções sempre executem no contexto do schema 'public', prevenindo potenciais ataques de sequestro de caminho de busca (path hijacking). É uma melhoria de segurança não destrutiva.

## Metadata:
- Schema-Category: "Safe"
- Impact-Level: "Low"
- Requires-Backup: false
- Reversible: true

## Structure Details:
- Functions modified:
  - public.handle_new_user()
  - public.get_user_perfil(uuid)

## Security Implications:
- RLS Status: N/A
- Policy Changes: No
- Auth Requirements: N/A
- Mitiga o risco de path hijacking, aumentando a segurança das funções.

## Performance Impact:
- Indexes: None
- Triggers: None
- Estimated Impact: Nenhum impacto de performance esperado.
*/

-- Corrige a função que cria o perfil do usuário
ALTER FUNCTION public.handle_new_user()
SET search_path = public;

-- Corrige a função que obtém o perfil do usuário
ALTER FUNCTION public.get_user_perfil(user_id uuid)
SET search_path = public;
