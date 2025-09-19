/*
# [SECURITY] Harden Functions
This migration hardens existing database functions by explicitly setting their search_path. This is a security best practice that prevents potential hijacking attacks by ensuring functions only search for objects in schemas you trust.

## Query Description:
- **Operation:** This script alters two existing functions (`get_user_perfil` and `handle_new_user`).
- **Impact:** It sets the `search_path` to `public`. This change has no impact on existing data and is purely a security enhancement. It makes the functions more secure and resolves the 'Function Search Path Mutable' warnings from the Supabase advisor.
- **Safety:** This is a safe, non-destructive operation.

## Metadata:
- Schema-Category: "Safe"
- Impact-Level: "Low"
- Requires-Backup: false
- Reversible: true (by altering the function again to reset the search_path)

## Structure Details:
- Functions affected:
  - `public.get_user_perfil(uuid)`
  - `public.handle_new_user()`

## Security Implications:
- RLS Status: No change
- Policy Changes: No
- Auth Requirements: Admin privileges to alter functions.
- **Benefit:** Mitigates the risk of search_path hijacking, improving overall database security.

## Performance Impact:
- Indexes: None
- Triggers: None
- Estimated Impact: Negligible. This is a metadata change on function definitions.
*/

-- Harden get_user_perfil function
ALTER FUNCTION public.get_user_perfil(user_id uuid) SET search_path = public;

-- Harden handle_new_user function
ALTER FUNCTION public.handle_new_user() SET search_path = public;
