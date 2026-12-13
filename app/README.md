# ELSMKARY MEDIA Workspace

An isolated PWA workspace added without changing the existing public website.

## Preview
Serve this folder over HTTPS or with a local static server. Open `index.html`.

## Current prototype
- Arabic RTL responsive interface
- Service catalogue and client intake form
- Local browser storage for demo requests
- CSV export
- PWA manifest and service worker

## Important production work still required
This is a front-end prototype. Local browser storage is not shared between devices and is not a secure staff system. Before real client use, connect an authenticated backend (e.g. Supabase) with role-based access, server-side validation, backups, audit history, file storage, and privacy controls. Configure Capacitor after backend integration to package iOS and Android apps. The existing site root has not been modified.
