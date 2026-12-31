# Rail Circle 🚆

**Rail Circle** ek Android/Web passenger community app hai (Flutter + Firebase + Cloudflare-ready) jahan train aur station rooms me passengers live updates share kar sakte hain.

> **Disclaimer:** Rail Circle ek independent passenger community app hai. Iska Indian Railways, IRCTC, CRIS, ya NTES se koi official sambandh nahi hai.

---

## 📱 Features & Screens

1. **Splash Screen** — 3 second branding screen, phir Home screen.
2. **Home Screen**
   - App header + Dark/Light mode toggle (saved locally)
   - Profile card (photo, naam, `>` button)
   - **Route Planner** (`From` / `To` → Search Trains)
   - **Train Room** search + Recent & Pinned Trains list
   - **Station Room** search + Recent Stations list
   - Bottom navigation: **Home**, **Profile**, **Leaderboard**, **Other Services**
3. **Route Search (`Results`)**
   - Matching trains ki list, timings, classes, aur har train ke saamne **Pin** button.
4. **Date-First Room Entry**
   - Train select karne par pehle journey **Date** poochhi jaati hai, phir us date ke room me entry hoti hai.
5. **Train Room (`STATUS` + `COMMUNITY`)**
   - **STATUS tab:** NTES / *"Where is my Train"* style vertical route & live location timeline (`Demo` badge jab API key na ho).
   - **COMMUNITY tab:**
     - Hamesha top par **IMPORTANT UPDATES** card (pinned + high-upvote messages auto-promote hote hain).
     - Har message par 👍 / 👎 voting, `⋮` menu se **Copy**, **WhatsApp Share**, **Report** (Admin Review ke liye), aur **Block User**.
     - **Room Screenshot Share:** Room ka live screenshot capture karke status + app link ke saath WhatsApp/apps par share karne ka option.
6. **Station Room** — Station-wise updates card, live chat, 👍/👎, report, block, aur screenshot share.
7. **Login & Profile**
   - Messages bina login ke dekh sakte hain; message bhejne, vote, ya report karne par Google Login prompt aata hai.
   - Profile me photo, naam, Sign in/Sign out, Blocked Users list, Privacy Policy & Disclaimer, Reported Messages review (demo), aur **Delete Account & Local Data** button.
8. **Leaderboard**
   - Weekly, Monthly, All Time rankings.
   - Spam/repeat messages (10s cooldown + recent duplicate check) leaderboard me count nahi hote.
9. **Other Services (16 Services)**
   - **Seat Swap** (Private PNR verification — PNR kisi doosre user ko nahi dikhta; TTE consent note)
   - **Train Help** (AI Auto Msg chat assistant)
   - **PNR Status** (Separate API layer, Demo fallback)
   - **Lost and Found** + RailMadad link
   - **Parking Map** (Google Maps integration)
   - **Cheap Deal** (Demo)
   - **Important Links** (IRCTC, NTES, UTS, RailMadad, eCatering)
   - **MST Reminder** (Monthly Season Ticket expiry tracker)
   - **Women Safety** (Nearest RPF number + `139` + `112` + WhatsApp SOS)
   - **Journey Reminder** (PNR se upcoming journey save)
   - **Join Group Carrom** (Mini Carrom board + room invite)
   - **Help for Help** (Community help board)
   - **RailOne Features** (Official RailOne app redirect)
   - **Share Referral Benefits**
   - **Wifi Required** (RailWire Free Wi-Fi guide)
   - **Smoking Rules** (Railways Act & COTPA penalty awareness)

---

## 🏗️ Technical Architecture

- **Code Structure:**
  - `lib/main.dart` — App entry, Splash, Shell, Home, Route Search, Room navigation
  - `lib/theme.dart` — Dark & Light Material 3 theme
  - `lib/services/train_api.dart` — Separate Train Status, Route Search, PNR, & Station API layer (Demo fallback, no scraping)
  - `lib/data.dart` — Firebase Auth, Firestore, Remote Config + Cloudflare dual chat adapter, anti-spam, block/report, local persistence
  - `lib/room.dart` — Train/Station Room, NTES-style Status timeline, Community chat, Screenshot sharing
  - `lib/tabs.dart` — Profile, Leaderboard, Other Services grid
  - `lib/services_screens.dart` — Dedicated screens for all 16 services

### Hybrid Backend (Firebase + Cloudflare Remote Config Switch)
- **Firebase (Free Spark Plan):** Google Auth, Firestore Realtime Chat, Leaderboard, Reports, Remote Config.
- **Cloudflare Dual Chat Adapter (Zero-App-Update Switch):**
  - App me pehle se **Firebase Remote Config** aur Cloudflare HTTP adapter (`chat_backend`, `cf_worker_url`) laga hua hai.
  - Default mode `firebase` hai. Future me bheed badhne par **Firebase Console → Remote Config** me `chat_backend = "cloudflare"` aur `cf_worker_url` set karne par bina Play Store app update ke chat Cloudflare par shift ho jayega.

---

## 🛡️ Play Store & Legal Compliance Checklist

- ✅ **No Web Scraping:** Sanctioned API layer + Demo fallback.
- ✅ **Official Redirects:** Ticket booking ke liye IRCTC / RailOne / UTS par redirect.
- ✅ **PNR Privacy:** Seat Swap & Journey Reminder me PNR doosre users ko kabhi nahi dikhta.
- ✅ **UGC Policy:** Community Guidelines dialog, Report button, Block User + Unblock list, Admin review queue.
- ✅ **Account Deletion:** Profile me Delete Account & Local Data option.
- ✅ **Tobacco Policy:** Smoking Rules & Fine awareness only (no shop links).
- ✅ **Unofficial Disclaimer:** Home & Profile me clear disclaimer.

---

## 📱 Mobile-Friendly Setup & Build Guide

### 1. GitHub Variables & Secrets (`Settings → Secrets and variables → Actions`)
- **Variables:**
  - `FB_API_KEY`
  - `FB_APP_ID`
  - `FB_SENDER_ID`
  - `FB_PROJECT_ID`
- **Secrets:**
  - `RAIL_API_KEY` (Live Railway Status / PNR API key — optional; khali hone par Demo mode chalega)

### 2. Workflows (`.github/workflows/`)
- **Web Preview (`web.yml`):** Push par automatic GitHub Pages par deploy hota hai (`https://420anshulkumar6-ops.github.io/Rail-Circle-v2/`).
- **Fast Debug APK (`debug-apk.yml`):** Manual trigger (`workflow_dispatch`) — testing ke liye fast debug APK.
- **Release APK (`apk.yml`):** Manual trigger (`workflow_dispatch`) — release APK build.
- **Firebase Studio / Project IDX (`.idx/dev.nix`):** Mobile browser me live Hot Reload preview ke liye.
