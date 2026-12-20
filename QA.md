# CircleMate v2 verification

- Vite production build passes.
- Browser verification in local Playwright Chromium: desktop 1440×960, mobile 390×844. The original visual style was retained, and submission, review queue, history, and role-switch controls inspected in rendered screenshots. Mobile horizontal overflow: false. No uncaught runtime errors.
- End-to-end demo: ordinary member role submits new records with consent; no pending record appears in directory; member has no admin navigation. Administrator sees queue, edits name and category before approving, rejects another with reason, edits a published profile, and directly creates a published profile. Member sees only approved profiles and sees own approved/rejected history with reason.
- SQL smoke test in local PGlite with compatible mocked auth/storage schemas: membership, consent required, member cannot publish/edit/approve/change submission status, pending record and photo invisible to other members, admin can view/edit and approve atomically, duplicate approval prevented, rejected record not published, published photo visible only to room members, cross-room isolation.
- Real Supabase Auth, Storage, API and Vercel deployment have not been exercised. Validate in a live test project before production.
- v2 schema is for a new project; it is not a migration of an existing v1 database. If v1 was deployed, backup and perform a dedicated data migration.
