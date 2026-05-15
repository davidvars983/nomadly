# Nomadly – iOS Setup Guide

## Stack
- **SwiftUI** (iOS 17+)
- **Supabase** – Postgres + Realtime for live group location
- **MapKit** – built-in, no extra dependency

---

## 1. Create the Xcode Project

1. Open Xcode → **File > New > Project**
2. Choose **App** (iOS), click Next
3. Set:
   - Product Name: `Nomadly`
   - Team: your Apple Developer team
   - Bundle ID: `com.yourname.nomadly`
   - Interface: **SwiftUI**
   - Language: **Swift**
4. Save into this repo folder (so it sits alongside the `Nomadly/` source directory)
5. Delete the auto-generated `ContentView.swift` and `NomadlyApp.swift` — you'll use the ones from this repo

---

## 2. Add the Source Files

Drag the entire `Nomadly/` folder into your Xcode project navigator:
- Check **"Copy items if needed"** → **No** (files are already in the repo)
- Add to target: **Nomadly** ✓

---

## 3. Add the Supabase Swift SDK

1. In Xcode: **File > Add Package Dependencies…**
2. Paste this URL:
   ```
   https://github.com/supabase/supabase-swift
   ```
3. Set version rule: **Up to Next Major** from `2.0.0`
4. Add the **Supabase** product to the **Nomadly** target

---

## 4. Set Up Supabase

### Create a project
1. Go to [supabase.com](https://supabase.com) → New Project
2. Note your **Project URL** and **anon public key** (Settings → API)

### Run the schema
1. Supabase Dashboard → SQL Editor → New Query
2. Paste the contents of `supabase/schema.sql` and click **Run**

### Enable Realtime
1. Dashboard → Database → Replication
2. Toggle on the `rider_locations` table for **INSERT**, **UPDATE**, **DELETE**

### Add your keys
Open `Nomadly/Config/Supabase.swift` and replace:
```swift
"https://YOUR_PROJECT.supabase.co"   →  your Project URL
"YOUR_ANON_KEY"                       →  your anon/public key
```

> **Never commit real keys.** Use Xcode build settings or a local `.xcconfig`
> excluded from git for production.

---

## 5. Configure Info.plist

In Xcode, select the `Nomadly` target → **Info** tab, and add:

| Key | Value |
|-----|-------|
| Privacy - Location When In Use Usage Description | "Nomadly shows your location on the group ride map..." |
| Privacy - Location Always and When In Use Usage Description | "Nomadly needs background location so the group map stays live while your phone is in your pocket." |
| Required background modes | `location` |

(These are already in `Nomadly/Resources/Info.plist` — just make sure Xcode is using that file.)

---

## 6. Run

- Select an **iPhone simulator** (iOS 17+) or a real device
- Build & Run (`⌘R`)
- You'll see the Ride List screen
- Tap **+** to create a ride, then tap it to open the live map

For real multi-rider testing, run the app on two physical iPhones with the same Supabase project.

---

## Architecture Overview

```
NomadlyApp
└── RideListView            ← list of open rides, create new
    └── RideMapView         ← live map screen (core feature)
        ├── RideMapViewModel    ← state, timer, distance
        ├── RideRealtimeService ← Supabase Realtime subscribe/broadcast
        ├── LocationService     ← CoreLocation wrapper
        ├── RideHUDView         ← speed / distance / riders overlay
        └── RiderMarkerView     ← individual rider pin on map
```

## What's Next (build order)

1. **Auth** – Supabase email/phone sign-up with account type (child/teen/adult)
2. **Parental dashboard** – parent account linked to child, live location view
3. **Route planning** – GPX import, battery range estimator
4. **Safety: crash detection** – CoreMotion sudden deceleration → SOS countdown
5. **Community feed** – post-ride photo sharing, achievements
