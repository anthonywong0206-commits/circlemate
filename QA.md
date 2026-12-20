# CircleMate v4 verification

- Vite production build succeeds. Checked responsive rendering at desktop 1440×960 and mobile 390×844 in local Chromium via Playwright (local file preview cannot be reached by the remote browser).
- The reference supplied by the user informed the portrait-first hierarchy, gradient, concise overlay labels, and click-to-expand interaction. Original CircleMate colors, typography, buttons, navigation, and room-specific identity remain distinct. No copied app branding or verification badge.
- Visual review: inspected photo crop, gradient/text contrast, card spacing, navigation and controls, modal details, questionnaire headings/progress, selected and custom interest pills, and mobile layout. Mobile browsing card height adjusted to keep actions visible above navigation.
- Browser end-to-end: tap photo for full profile; next profile works; one-question-at-a-time input, step progress, back retains answers, optional skip, preset/custom interest selection, invalid Instagram blocked, consent required, submitted record hidden from directory, admin edits district/IG and approves, final published details show normalized link. No horizontal mobile overflow or uncaught runtime errors.
- Local SQL test using PGlite with mocked auth/storage schemas tested fresh v4 schema and v3-to-v4 upgrade: existing administrator-only creation and room isolation, consent, pending and approved fields, invalid Instagram links and long districts rejected, membership, approval and photo permissions retained.
- Vercel and real Supabase Auth/Storage/API were not exercised; test in a real test project before production. For previously deployed v3, use upgrade_v3_to_v4.sql after backup rather than running the full fresh schema.

### 邀請碼入口更新

- 共享專案遷移保留既有房間、邀請碼、成員與資料；實際 Supabase 測試於交易內回滾。
- SQL/RLS 測試：全站精確邀請碼查找、無效邀請碼、跨房碼、匿名禁止、輪換失效、現有成員不重複、私有資料及審批均通過。
- 本機瀏覽器測試：一般網址與專屬網址入口、錯誤提示、舊式連結不自動加入、重新整理、後台獨立複製網址和邀請碼、成員管理入口禁止、瀏覽及提交、390px 無橫向溢出及無頁面錯誤。
