# 圈友 CircleMate

同一班別、公司、義工團隊或活動參加者的私人認識平台。以邀請碼控制房間，提供逐個瀏覽、成員圖鑑、私人收藏、個人檔案及由自訂欄目自動產生的子群組。

## 1. 在電腦試用（無需資料庫）

安裝 Node.js 20 或以上。解壓縮本專案後，在包含 package.json 的資料夾執行：

```bash
npm ci
npm run dev
```

打開終端機顯示的 localhost 網址。未設定 Supabase 環境變數時，網站會以示範模式啟動，內置虛構人物及 AI 生成頭像，資料儲存在瀏覽器 localStorage，不會跨電腦同步。示範房間邀請碼為 **CIRCLEMATE**。示範模式可測試新增房間、個人資料、欄目、分類群組、收藏等功能。

## 2. 建立 Supabase 正式後端

1. 登入 Supabase，建立一個獨立的新 project。建議先以測試專案驗證，不要直接覆蓋已使用中的資料庫。
2. 打開 SQL Editor，將 `supabase/schema.sql` 的完整內容貼上並執行一次。這會建立資料表、索引、權限政策、房間 RPC 和私人相簿 bucket。
3. 在 Authentication 啟用 Email/Password 登入。保留電郵驗證，並在 URL Configuration 設定正式 Vercel 網址作 Site URL；將需要使用的本地開發網址加入 Redirect URLs。
4. 在 Project Settings / API 找到 Project URL 及 Publishable key（或舊版 anon key）。不要將 secret 或 service-role key 放入前端。
5. 複製 `.env.example` 為 `.env.local`，填入：
   - `VITE_SUPABASE_URL`
   - `VITE_SUPABASE_PUBLISHABLE_KEY`
6. 重新啟動開發伺服器。正式模式會顯示註冊／登入頁，而不會顯示示範資料。
7. 註冊第一個帳戶，驗證電郵，登入並建立房間。建房者自動成為該房間管理員，無需手動指定 admin。
8. 從管理後台 > 房間設定複製邀請碼，分享給其他成員。用第二個帳戶加入房間、填寫檔案及自訂欄目。
9. 使用不同帳戶建立第二個房間，測試跨房間資料隔離、管理員權限以及私人頭像讀取權限；在 Supabase Dashboard 執行 Security Advisor 檢查，再正式推出。

> 此專案的 SQL 是一次性部署腳本，並非可重複執行的遷移。首次配置請用空白的新 project。正式使用前務必測試資料庫及 RLS；本交付沒有連接真實 Supabase 專案。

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
6. 部署後註冊兩個測試帳戶，建立及加入房間，再確認正式登入、照片上傳、欄目及成員權限運作。

```bash
npm run build
```

Vercel 負責前端網站，Supabase 負責身份認證、資料庫及檔案儲存，GitHub 保管及版本控制程式碼。

## 5. 功能與資料模型

| 場景 | 功能 |
|---|---|
| 登入 | Supabase Email/Password 註冊及登入 |
| 房間 | 管理員建立、產生和重新生成邀請碼；用戶輸入邀請碼加入 |
| 探索 | 左右掃看／按鈕切換／鍵盤箭咀、成員完整資料、收藏 |
| 圖鑑 | 姓名、經驗、興趣關鍵字；MBTI、興趣、自訂欄目篩選 |
| 我的檔案 | 姓名、選填年齡、星座、MBTI、經驗、興趣、簡介、上傳頭像 |
| 子群組 | 管理員建立「科目／組別／部門」分類；每個選項形成小組，成員選擇後自動加入 |
| 管理後台 | 管理房間名稱、簡介、邀請碼、欄目、新增／編輯／刪除欄目、移除普通成員 |
| 收藏 | 只供本人查看，不顯示人氣排名或通知被收藏者 |

資料表：rooms、room_members、profiles、room_fields、profile_values、favorites。
房間邀請碼獨立保存在不暴露給 Data API 的 private.room_invites；透過受權限檢查的 RPC 使用。
自訂欄目目前是單選；子群組是動態分類列表，不含聊天、群組討論、配對或私人訊息。
用戶不同房間的檔案可獨立管理。正式模式使用 private Storage bucket，限同房成員透過短期簽署網址瀏覽頭像。

## 6. 正式推出前的注意事項

- 本網站用途是認識同學／同事而非戀愛配對。收藏屬私人功能，不作公開人氣或關係排行。
- 建議由房間成員自願填寫；年齡、星座、MBTI 等資料選填。
- 建議加入組織自己的私隱聲明、使用條款、舉報機制及資料保留／刪除流程，尤其涉及員工或未成年學生時。不要將本平台資料用作招聘或學業評審。
- 正式推出前完善帳戶刪除、退出房間、忘記密碼和房間擁有權轉移等生命週期功能；目前 MVP 只有登入、註冊、房間管理和成員移除。資料庫已有離開房間 RPC，但前台尚未提供其操作頁。
- 私人照片使用簽署網址，已發出的網址在有效期內仍可使用；儲存檔案須有管理員清理機制。搭配 Supabase Auth 防濫用設定、驗證電郵、適當 Rate Limit 及房間邀請碼輪換。
- 邀請碼並非持有人身份驗證，加入後即可瀏覽同房受允許資料；不應公開分發。如需更嚴格的同學／員工核實，建議增設管理員審批或網域限制。
- 上線前請在測試專案驗證 RLS、跨房間隔離、頭像權限與實際電郵登入流程。
