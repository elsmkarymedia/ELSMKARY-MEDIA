# Security notes — ELSMKARY RECORDS

- Never commit API keys, passwords, private tokens, service-role keys, or payment credentials.
- Keep production secrets in the hosting provider's encrypted environment-variable settings, not in HTML, JavaScript, or GitHub files.
- Use public client keys only when the provider explicitly documents them as safe for browser use and protects data with server-side authorization rules.
- Route privileged actions (artist accounts, release uploads, rights documents, payments, and admin operations) through authenticated server-side endpoints.
- The current site is a public information and request-intake frontend. It does not yet authenticate artists, store uploaded audio, or submit releases directly to streaming services.
- Before enabling those capabilities, choose the distribution partner, authentication/database provider, file-storage provider, and payment provider; then configure their credentials privately in the hosting environment.
