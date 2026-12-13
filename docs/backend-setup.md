# ELSMKARY MEDIA — backend connection

## Architecture
- Frontend: `app/` (static PWA; public website root is untouched).
- Backend: Supabase Auth + Postgres + Row Level Security.
- Migration: `supabase/migrations/001_initial_schema.sql`.
- Browser client: `app/supabase-config.js` uses the public Project URL and publishable key.

## Activate the database
1. Open the Supabase project dashboard.
2. Open SQL Editor → New query.
3. Copy the complete contents of `supabase/migrations/001_initial_schema.sql` from this repository.
4. Paste it into SQL Editor and press Run.
5. Confirm the tables exist under Database → Tables.

## Authentication and first owner
1. Open the app at its deployed `/app/` path and use the دخول tab to create the owner's account.
2. If email confirmation is enabled, confirm the email first.
3. In Supabase SQL Editor, run the query below, replacing the email with the exact verified owner account email:

```sql
update public.profiles p
set role = 'owner', is_active = true
from auth.users u
where p.id = u.id and lower(u.email) = lower('OWNER_EMAIL_HERE');
```

4. Confirm the profile role is `owner`. Do not promote users based only on a name or an unverified email.

## Roles
- owner: overall platform owner.
- admin: administrative access.
- manager: operational access to clients, requests and projects.
- staff: internal operations.
- client: may submit and view only their own service requests.

## Security notes
- RLS is enabled on all business tables.
- Browser code uses only the publishable key; it is designed for client-side exposure.
- Never expose the service_role key in browser code, GitHub, or public environment variables.
- The shadcn Supabase Library blocks and Next.js SSR package are not required by this static HTML app.
- Before production, test every role and RLS policy, configure password reset and verified email signup, rate limits, backups, and storage policies. Role changes must remain under trusted administrative control.
