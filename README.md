# 圈友 CircleMate v4 · 相片探索與逐題問卷版

同一班別、公司、義工團隊或活動參加者的私人成員名冊。由平台管理員建立各自獨立的私人房間及邀請連結，管理員統一建立及更新公開人物檔案，普通成員以逐題問卷協助提交新檔案，批准後才公開至探索、成員圖鑑及自動子群組。登入帳戶與人物檔案分離，人物不必註冊帳戶。

## 正式網站（共享 Supabase 專案）

圈友正式網站：https://circlemate.vercel.app；平台管理：https://circlemate.vercel.app/#/admin。

目前正式環境已使用專屬命名空間，資料庫遷移已執行。新版邀請碼入口需另執行 `supabase/shared_room_code_entry.sql`（正式資料庫已執行，可安全重複套用）。日後如需在綜合 Supabase project 重新部署，請參閱本文末段「共享 Supabase 專案部署」，使用 `supabase/shared_project_schema.sql`，並設定 `VITE_SUPABASE_NAMESPACE=circlemate`。切勿將下方的獨立專案 schema.sql 執行於已使用中的共用資料庫。

## 1. 在電腦試用（無需資料庫）

安裝 Node.js 20 或以上。解壓縮本專案後，在包含 package.json 的資料夾執行：

```bash
npm ci
npm run dev
```

打開終端機顯示的 localhost 網址。未設定 Supabase 環境變數時，網站會以示範模式啟動，內置虛構人物及 AI 生成頭像，資料儲存在瀏覽器 localStorage，不會跨電腦同步。示範房間為「社工同學會」。透過「管理後台 → 平台房間管理」可測試建立私人房間及複製專屬網址，亦可測試提交檔案、審批、公開檔案維護、欄目、分類群組、收藏等功能。示範網址及資料只適用於同一瀏覽器，不能作真實跨裝置邀請。右上方可在「管理員」與「普通成員」示範帳戶之間切換。兩個示範帳戶已加入同一房間；切換僅用於本機預覽，正式模式沒有身份切換按鈕。舊版示範資料與新版分開保存。

## 2. 建立 Supabase 正式後端

1. 登入 Supabase，建立一個獨立的新 project。建議先以測試專案驗證，不要直接覆蓋已使用中的資料庫。
2. 打開 SQL Editor，將 `supabase/schema.sql` 的完整內容貼上並執行一次。這會建立資料表、索引、權限政策、房間 RPC 和私人相簿 bucket。
3. 在 Authentication 啟用 Email/Password 登入。保留電郵驗證，並在 URL Configuration 設定正式 Vercel 網址作 Site URL；將需要使用的本地開發網址加入 Redirect URLs。
4. 在 Project Settings / API 找到 Project URL 及 Publishable key（或舊版 anon key）。不要將 secret 或 service-role key 放入前端。
5. 複製 `.env.example` 為 `.env.local`，填入：
   - `VITE_SUPABASE_URL`
   - `VITE_SUPABASE_PUBLISHABLE_KEY`
6. 重新啟動開發伺服器。正式模式會顯示註冊／登入頁，而不會顯示示範資料。
7. 註冊第一個帳戶並驗證電郵。由受信任的 Supabase 專案擁有人在 SQL Editor 執行以下 SQL（將電郵替換為實際已註冊的管理員電郵），授予平台管理員權限：

   ```sql
   insert into private.platform_admins(user_id)
   select id from auth.users where email = 'YOUR_ADMIN_EMAIL'
   on conflict do nothing;
   ```

   登出再登入後，開啟網站的 `/#/admin` 頁面，建立房間。只有平台管理員可建立房間；建房者自動成為該房間的管理員。 
8. 從平台房間管理複製專屬邀請網址，分享給其他成員（格式：`https://your-domain/#/room/ROOM_UUID`，並另行分享邀請碼）。用另一個帳戶登入該房間的獨立網址、加入並提交一個新人物檔案。確認此時探索、圖鑑及子群組未顯示該人物。管理員到「檔案審批」修改資料並批准，然後確認網站顯示已公開的檔案，以及提交者只可查看自己的審批紀錄。
9. 由平台管理員建立第二個房間，使用不同測試帳戶確認未獲邀請的房間及檔案均不可見，並確認普通帳戶直接開啟管理入口或呼叫建房 RPC 亦會被拒絕；測試私人頭像讀取權限；在 Supabase Dashboard 執行 Security Advisor 檢查，再正式推出。

> v4 SQL 是一次性部署腳本，並非可重複執行的遷移。首次配置請用空白的新 project。若已部署 v3，備份後可在 SQL Editor 執行 `supabase/upgrade_v3_to_v4.sql`，保留既有房間和檔案，增加兩個選填欄目及更新原有 RPC。若已部署更早版本，須先完成對應遷移；切勿直接覆蓋已使用中的資料庫。正式使用前務必測試資料庫及 RLS；本段只適用於獨立專案的新部署。

## 3. 上傳 GitHub

建立一個**私人** repository，解壓後將本專案內容上傳（包含 `.env.example`，但不要上傳 `.env.local`）。或在專案資料夾執行：

```bash
git init
git add .
git commit -m "Initial CircleMate release"
git branch -M main
git remote add origin https://github.com/YOUR-ACCOUNT/YOUR-REPOSITORY.git
git push -u origin main
```

## 4. 部署 Vercel

1. Vercel 選擇 Add New Project 並 import GitHub repository。
2. Framework preset：Vite。
3. Install：`npm ci`；Build：`npm run build`；Output：`dist`。
4. 加入上方兩個 Supabase 環境變數至 Production（需要時也加至 Preview）。
5. Deploy，並將部署 URL 加到 Supabase Auth 的 URL Configuration。
6. 部署後註冊測試帳戶，按第 2 節授予指定帳戶平台管理員權限，再建立及加入房間，確認正式登入、照片上傳、欄目、提交、審批與房間權限運作。

```bash
npm run build
```

Vercel 負責前端網站，Supabase 負責身份認證、資料庫及檔案儲存，GitHub 保管及版本控制程式碼。

## 5. 功能與資料模型

| 場景 | 功能 |
|---|---|
| 登入 | Supabase Email/Password 註冊及登入 |
| 房間 | 只由平台管理員於獨立後台建立；生成專屬邀請網址；已加入的帳戶亦需在前台房間入口輸入邀請碼；前台沒有房間清單、切換或建立功能 |
| 探索 | 大幅相片卡片、底部簡要姓名／年齡／居住地區／性格／興趣、左右掃看／按鈕切換、點擊顯示完整資料、收藏 |
| 圖鑑 | 姓名、經驗、興趣關鍵字；MBTI、興趣、自訂欄目篩選 |
| 提交檔案 | 逐題問卷：姓名、上傳頭像、選填年齡、居住地區（香港十八區或其他）、星座、MBTI、興趣多選泡泡及自訂、經驗、簡介、Instagram、房間自訂欄目；返回修改、確認同意及提交審批 |
| 我的提交 | 自己的提交紀錄及待審／已批准／未獲批准狀態；拒絕原因（如有） |
| 公開檔案 | 只有管理員可直接建立、修改或移除；可編輯地區及 Instagram；正式連結只接受 Instagram 個人檔案網址／帳號，詳情頁中顯示。身份帳戶無需對應人物檔案 |
| 檔案審批 | 管理員預覽並編輯提交資料後批准公開，或拒絕並提供原因；避免重複批准 |
| 子群組 | 管理員建立「科目／組別／部門」分類；每個選項形成小組，按已公開檔案的分類自動顯示 |
| 管理後台 | 平台管理員管理自己負責的房間、創建房間、複製邀請網址；房間管理員管理該房公開檔案、待審資料、設定、邀請連結、欄目和普通登入帳戶 |
| 收藏 | 只供本人查看，不顯示人氣排名或通知被收藏者 |

資料表：rooms、room_members、profiles、profile_submissions、room_fields、profile_values、favorites。profiles 只存已公開人物檔案，profile_submissions 獨立存提交及審批狀態。
房間邀請碼獨立保存在不暴露給 Data API 的 private.room_invites；透過受權限檢查的 RPC 使用，必須與指定房間相符。private.platform_admins 由受信任的資料庫管理者設定，前台無法自行取得平台管理員權限。
自訂欄目目前是單選；子群組是動態分類列表，不含聊天、群組討論、配對或私人訊息。
不同房間的會員、名冊檔案、提交紀錄、欄目、自動群組及收藏均按房間分開。登入後只有指定房間已加入的成員才能查看其內容；網址內的 UUID 並不等於授權。即使同一帳戶被分別邀請加入多間房間，前台仍不提供跨房列表或切換，各房間須以各自網址進入。邀請碼獨立於網址，可輪換；輪換後舊邀請碼不能通過前台進房驗證，房間網址及已加入者的原有會員資格不變。正式模式使用 private Storage bucket：待審照片只供上傳者和同房管理員查看；其他成員只有在相片被公開檔案引用後才能取得短期簽署網址。已批准的資料仍只在房間內公開。

## 6. 正式推出前的注意事項

- 本網站用途是認識同學／同事而非戀愛配對。收藏屬私人功能，不作公開人氣或關係排行。
- 提交資料應先取得當事人同意；年齡、星座、MBTI、IG、居住地區等資料選填。僅收集概略地區，無需地址。IG 外部連結會在新分頁打開。管理員公開前應核對同意及資料正確性。
- 建議加入組織自己的私隱聲明、使用條款、舉報機制及資料保留／刪除流程，尤其涉及員工或未成年學生時。不要將本平台資料用作招聘或學業評審。
- 正式推出前完善帳戶刪除、退出房間、忘記密碼和房間擁有權轉移等生命週期功能；目前 MVP 包含登入、註冊、房間管理、名冊檔案及審批、登入帳戶移除。刪除登入權限不會刪除獨立存在的公開人物檔案。資料庫已有離開房間 RPC，但前台尚未提供其操作頁。
- 私人照片使用簽署網址，已發出的網址在有效期內仍可使用；已拒絕或不再使用的提交資料及舊照片須有資料保留／管理員清理機制；MVP 暫未提供提交歷史永久清除介面。搭配 Supabase Auth 防濫用設定、驗證電郵、適當 Rate Limit 及房間邀請碼輪換。
- 邀請碼並非持有人身份驗證，加入後即可瀏覽同房受允許資料；不應公開分發。如需更嚴格的同學／員工核實，建議增設管理員審批或網域限制。
- 上線前請在測試專案驗證 RLS、跨房間隔離、頭像權限與實際電郵登入流程。


## 共享 Supabase 專案部署（不覆蓋其他網站）

若多個網站共用同一個 Supabase project，不可執行上述未加前綴的 schema.sql。先檢查是否已有 circlemate_ 開頭的資料表 / 函數、circlemate_private schema 或 circlemate-avatars bucket，然後使用 supabase/shared_project_schema.sql。Vercel 加入 VITE_SUPABASE_NAMESPACE=circlemate；原本的 VITE_SUPABASE_URL 及 VITE_SUPABASE_PUBLISHABLE_KEY 仍須設定。
在 SQL Editor 為已註冊及驗證的管理員帳戶授權（請替換為指定電郵）：

```sql
insert into circlemate_private.platform_admins(user_id)
select id from auth.users where lower(email) = lower('ADMIN_EMAIL') and email_confirmed_at is not null
on conflict do nothing;
```

由於登入服務共用，其他網站的帳戶本身不代表已加入 CircleMate 的任何房間。請在 Supabase Authentication → URL Configuration 的 Redirect URLs **新增**圈友正式網址，而不是覆寫其他網站的 Site URL。邀請仍須匹配房間及有效代碼。

### 邀請碼入口（新版）
一般網址可輸入邀請碼精確尋找房間，專屬房間網址則必須輸入相符的邀請碼。前台不列出房間，不再將邀請碼置於網址。未登入用戶輸入邀請碼後先登入／註冊，伺服器再驗證；重新整理或返回入口後須重新驗證。管理員由管理後台開啟其有權管理的房間時，毋須經過普通成員入口。已公開檔案仍由管理員維護，成員提交後待審批。共享專案須執行 `supabase/shared_room_code_entry.sql`；獨立新專案使用已更新的 `schema.sql`。
