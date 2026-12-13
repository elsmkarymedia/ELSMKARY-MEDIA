# ELSMKARY MEDIA — backend connection

## Architecture
- Frontend: `app/` (static PWA; public website root is untouched).
- Backend target: Supabase Auth + Postgres + Row Level Security.
- Migration: `supabase/migrations/001_initial_schema.sql`.

## Create the backend project
1. Create a Supabase project in the ELSMKARY MEDIA organization.
2. Open SQL Editor and run the complete migration in `supabase/migrations/001_initial_schema.sql`.
3. In Project Settings → API, copy the Project URL and the publishable/anon key.
4. Add those two public client settings to the app configuration in the next integration step. Never put the service_role key in browser code, GitHub, or a public environment variable.

## Bootstrap the first owner
1. Sign up the owner's account through Supabase Auth.
2. In SQL Editor, run the following query, replacing the email with the exact owner account email:

```sql
update public.profiles p
set role = 'owner', is_active = true
from auth.users u
where p.id = u.id and lower(u.email) = lower('OWNER_EMAIL_HERE');
```

3. Confirm the matching profile has role `owner`. Do not promote users based only on a name or an unverified email.

## Roles
- owner: overall platform owner.
- admin: administrative access.
- manager: operational access to clients, requests and projects.
- staff: internal operations.
- client: may submit and view only their own service requests.

## Security notes
- RLS is enabled on all business tables.
- Browser code must use only the publishable/anon key.
- Never expose the service_role key.
- For production, add verified email signup, password reset, rate limits, backups, file-storage policies, and an audited server-side path for role changes.
- Staff role changes must not be self-service. Keep owner/admin changes under trusted administrative control.
