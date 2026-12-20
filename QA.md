# CircleMate v3 verification

- Vite production build passes.
- Browser verification in local Playwright Chromium: desktop 1440×960, mobile 390×844. Room lock, exploration, platform room management, room creation, share links, member-only room view and mobile layouts inspected. Mobile horizontal overflow: false.
- Demo end-to-end: normal room frontend has neither a room selector nor creation button; the administrator creates a room through the platform portal, copies its invite link and creates a separate profile. An ordinary member cannot access that unjoined room or the platform portal. Opening the correct invite link joins only that room; a wrong token fails. A room's directory shows only its own profiles.
- SQL smoke test in PGlite with compatible mocked auth/storage schemas: ordinary account cannot create rooms or list managed rooms, platform administrator can create and list managed rooms, room A token cannot join room B, room metadata and profiles remain isolated, ordinary member cannot edit or approve profiles, consent and atomic approval enforced, rotated token rejected, correct invite grants membership only to the designated room.
- Tested standalone HTML preview in local Chromium. Demo data and role switching are for local testing only; no real cross-device sharing in preview mode.
- Real Supabase Auth, Storage, API and Vercel deployment have not been exercised. Validate in a live test project before production.
- v3 schema is for a fresh project; it is not a migration of an existing v1/v2 database. If already deployed, back up the existing data and prepare a dedicated migration.
