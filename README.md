<div align="center">

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/banner-light.svg"/><img src="assets/readme/banner.svg" alt="Ridify: share the ride, split the fare, track it live" width="100%"/></picture>

<br/>

[![Live Demo](https://img.shields.io/badge/LIVE_DEMO-ridify.onrender.com-000000?style=for-the-badge&logo=render&logoColor=white&labelColor=1E1E1E)](https://ridify.onrender.com)
[![Watch Demo](https://img.shields.io/badge/WATCH-video_demo-000000?style=for-the-badge&logo=youtube&logoColor=white&labelColor=1E1E1E)](#-see-it-in-action)
[![User Manual](https://img.shields.io/badge/READ-user_manual-000000?style=for-the-badge&logo=readthedocs&logoColor=white&labelColor=1E1E1E)](USER_MANUAL.md)
[![Download](https://img.shields.io/github/v/release/priyanshusharan-cmd/ridify?style=for-the-badge&label=DOWNLOAD&logo=android&logoColor=white&labelColor=1E1E1E&color=000000)](#-download)

[![Flutter](https://img.shields.io/badge/Flutter-3.x-000000?style=flat-square&logo=flutter&logoColor=white&labelColor=1E1E1E)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.11-000000?style=flat-square&logo=dart&logoColor=white&labelColor=1E1E1E)](https://dart.dev)
[![Node.js](https://img.shields.io/badge/Node.js-20+-000000?style=flat-square&logo=nodedotjs&logoColor=white&labelColor=1E1E1E)](https://nodejs.org)
[![Express](https://img.shields.io/badge/Express-5-000000?style=flat-square&logo=express&logoColor=white&labelColor=1E1E1E)](https://expressjs.com)
[![MongoDB](https://img.shields.io/badge/MongoDB-Mongoose_9-000000?style=flat-square&logo=mongodb&logoColor=white&labelColor=1E1E1E)](https://www.mongodb.com)
[![Socket.IO](https://img.shields.io/badge/Socket.IO-4.8-000000?style=flat-square&logo=socketdotio&logoColor=white&labelColor=1E1E1E)](https://socket.io)
[![License: All Rights Reserved](https://img.shields.io/badge/License-All_Rights_Reserved-000000?style=flat-square&labelColor=1E1E1E)](LICENSE)

**[Features](#-features)** &nbsp;·&nbsp; **[Architecture](#-architecture)** &nbsp;·&nbsp; **[How it works](#-how-it-works)** &nbsp;·&nbsp; **[Tech stack](#-tech-stack)** &nbsp;·&nbsp; **[Download](#-download)** &nbsp;·&nbsp; **[Getting started](#-getting-started)** &nbsp;·&nbsp; **[Screenshots](#-screenshots)** &nbsp;·&nbsp; **[User manual](USER_MANUAL.md)**

</div>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

<div align="center">
  <picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/showcase-light.svg"/><img src="assets/readme/showcase.svg" alt="Ridify app screens: rider, driver and admin views" width="100%"/></picture>
</div>

## 🚗 What is Ridify?

**Ridify is a real-time, peer-to-peer ride-sharing app.** Drivers who are already making a trip offer their empty seats. Riders going the same way book those seats and pay only for the part of the route they ride.

**Version 2.0 is a complete redesign.** The app opens into a mountain drive that keeps running underneath log in, sign up and home. Offering a ride fits on one page, a running ride has one big button that always says what comes next, and Ridify draws its own clean map. Everything that moves is made for 60 frames a second.

Every ride is live. Drivers stream GPS over WebSockets, riders watch the car approach on the map, and everyone in the car shares a chat. Each step of the trip (request, accept, arrive, board, drop off, pay) is checked by the server and pushed to every phone instantly.

One Flutter codebase runs on **Android, iOS and the web**. It talks to a **Node.js + Express 5 + Socket.IO** backend on **MongoDB**, with an admin panel for moderation and KYC.

<br/>

<div align="center">
  <a href="https://lnkd.in/gAvUQw6V"><picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/award-light.svg"/><img src="assets/readme/award.svg" alt="Best UI/UX award, Hacktoberfest Hackday 26" width="100%"/></picture></a>
</div>

<br/>

<h2 id="-see-it-in-action">🎥 See it in action</h2>

<table>
<tr>
<td align="center" width="50%"><img src="assets/screenshots/splash.webp" width="78%" alt="Ridify opens into a mountain drive and glides into log in"/><br/><sub><b>Opening</b> · the film carries on into log in</sub></td>
<td align="center" width="50%"><img src="assets/screenshots/home.webp" width="78%" alt="Pulling down on Home makes the car drive while rides are checked"/><br/><sub><b>Pull to refresh</b> · the car drives until the answer is in</sub></td>
</tr>
</table>

<details>
<summary><b>Video demo of version 1</b></summary>

<br/>

<div align="center">
  <video src="https://github.com/user-attachments/assets/3a826832-d1e9-4e3c-9112-752425a210ce" controls="controls" style="max-width: 100%; height: auto;"></video>
</div>

</details>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## ✨ Features

<table>
<tr>
<td width="50%" valign="top">

### 🗺️ Live tracking
Nothing is tracked until the driver taps **Start**. Before that, the ride is a full-screen panel with no map. Once the ride starts, the driver sees every waiting rider and a multi-stop route, and each rider sees only the car, their own pickup and drop, and their route. A rider's position goes to the driver alone, and only until pickup.

</td>
<td width="50%" valign="top">

### 🧮 Smart seat matching
Rides are matched by how close pickup and drop-off are to the driver's route, counting the road between route points. A **sweep-line** check makes sure no part of the route is ever over capacity.

</td>
</tr>
<tr>
<td valign="top">

### 💰 Fair, distance-based fares
Each rider pays for **their own slice of the route**, not an equal share. The server recalculates every fare, so the client can't change the price.

</td>
<td valign="top">

### 💬 In-ride chat
Each ride gets its own chat for the driver and everyone in the car. Swipe a message to answer it, or send where you are with one tap.

</td>
</tr>
<tr>
<td valign="top">

### 🔐 OTP + JWT auth
Sign-up and login are verified by an email OTP (stored as a SHA-256 hash, 5 tries max). Passwords use bcrypt. The app keeps you signed in with access and refresh tokens and refreshes them silently.

</td>
<td valign="top">

### 🚦 Full ride lifecycle
`available → accepted → full → started → completed`, plus a separate per-passenger flow: request, accept, arrive, board, drop off, pay. Every transition uses optimistic locking.

</td>
</tr>
<tr>
<td valign="top">

### 🛡️ Admin & KYC
A dashboard with live stats, user management, bans, force-cancel, and review of driver ID documents (uploaded to Google Drive through Apps Script).

</td>
<td valign="top">

### 🎬 Made to move
A black-and-white look with 3D-rendered cars you can turn with your finger, a road map drawn on the phone, and a real clock and calendar. **Reduce Motion**, Low Power Mode, VoiceOver and large text are all respected.

</td>
</tr>
</table>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## 🏗️ Architecture

<div align="center">
  <picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/architecture-light.svg"/><img src="assets/readme/architecture.svg" alt="Ridify system architecture" width="100%"/></picture>
</div>

<br/>

| Layer | What lives there |
|---|---|
| **Clients** | Flutter app (`frontend/`) with `ApiClient` (auto-retries after a silent token refresh), `SocketService`, `flutter_secure_storage` and `geolocator`. The web build (`web-app/`) compiles the same `lib/`. |
| **Edge** | `helmet`, a locked-down CORS origin, rate limiters counted per account rather than per network (global, rides, wrong logins, OTP emails), a 1 MB JSON cap, the JWT `authenticate` middleware (with a ban check) and an `adminOnly` guard. |
| **API** | Express 5 routers for `/api/auth`, `/api/rides` and `/api/admin`, plus `/health`. Socket.IO authenticates the JWT during the handshake and auto-joins user, ride and global-search rooms. |
| **Domain** | Controllers for auth, rides and admin. Route matching and fares live in `utils/routeMatcher.js`, every ride change goes through the lock in `utils/rideStore.js`, seat capacity uses the sweep-line helpers in `utils/rideHelpers.js`, and `winston` handles logging. |
| **Data & services** | MongoDB (`users`, `rides`, `otpverifications`) with a `2dsphere` index and a 30-day TTL on finished rides. EmailJS sends OTPs and Google Apps Script stores KYC documents. OpenFreeMap, OSRM, Nominatim and Open-Meteo are called directly from the app. |

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## ⚙️ How it works

### The life of a ride

<div align="center">
  <picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/lifecycle-light.svg"/><img src="assets/readme/lifecycle.svg" alt="Animated ride lifecycle with Socket.IO events" width="100%"/></picture>
</div>

<br/>

Every step is a guarded `PATCH` on `/api/rides/...`. The controller checks the current state and who is asking, writes the change with an optimistic lock, and then emits to the ride's room:

| Step | Endpoint | Socket.IO event |
|---|---|---|
| Driver offers a ride | `POST /api/rides` | — |
| Rider requests seats | `PATCH /request/:id` | `new_ride_request` |
| Driver accepts / declines / removes | `PATCH /accept` · `/decline` · `/kick` | `ride_updated` · `passenger_kicked` |
| Driver starts the trip | `PATCH /start/:id` | `ride_started` |
| Live position | socket `driver_location_update` | `driver_location_update` |
| Arrive → board → drop off → pay | `PATCH /arrive` · `/board` · `/dropoff` · `/pay` | `driver_arrived` · `passenger_boarded` · `passenger_dropped` · `passenger_paid` |
| Trip ends | `PATCH /end/:id` | `ride_ended` |
| Chat | `POST /:id/chat` | `receive_message` |

### Sweep-line seat capacity

<div align="center">
  <picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/sweepline-light.svg"/><img src="assets/readme/sweepline.svg" alt="Animated sweep-line capacity check" width="100%"/></picture>
</div>

<br/>

A car with 4 seats can carry far more than 4 riders on one trip if they ride different stretches of it. Ridify turns every accepted booking into two events on the route, **+seats at pickup** and **−seats at drop-off**. It sorts them by route index (with drop-offs before pick-ups at the same index) and sweeps across them, tracking the running total. The request is accepted only if the peak stays within `totalSeats`.

```js
changes.sort((a, b) => a.index - b.index || a.change - b.change);   // drop-offs first
let current = 0, peak = 0;
for (const c of changes) { current += c.change; peak = Math.max(peak, current); }
return peak <= ride.totalSeats;
```

### Fair fares

Each rider's fare is worked out **on the server** from the part of the driver's route they actually ride:

```
rider fare = price per seat × seats × (rider's segment distance ÷ total route distance)
```

So a rider covering 40% of a ₹200 trip pays **₹80** per seat. Anyone riding 99% or more pays the full fare, which avoids rounding losses.

### Authentication flow

<div align="center">
  <picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/authflow-light.svg"/><img src="assets/readme/authflow.svg" alt="Authentication flow: OTP sign-up, JWT issue and silent refresh" width="100%"/></picture>
</div>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## 🧰 Tech stack

<div align="center">
  <img src="https://skillicons.dev/icons?i=flutter,dart,nodejs,express,mongodb,githubactions&theme=dark" alt="Flutter, Dart, Node.js, Express, MongoDB, GitHub Actions"/>
</div>

<br/>

<table>
<tr>
<th width="33%">📱 Frontend</th>
<th width="33%">⚙️ Backend</th>
<th width="33%">🌐 Services</th>
</tr>
<tr>
<td valign="top">

- **Flutter** · Dart 3
- `socket_io_client`: realtime
- `flutter_map` + `latlong2`: maps
- `video_player`: the films
- `geolocator`: GPS
- `flutter_secure_storage`: tokens
- `image_picker`: KYC uploads
- `http`: REST

</td>
<td valign="top">

- **Node.js** · **Express 5**
- **MongoDB** · Mongoose 9
- **Socket.IO** 4.8
- `jsonwebtoken` · `bcrypt`
- `helmet` · `express-rate-limit`
- `winston`
- `jest` · `supertest`

</td>
<td valign="top">

- **Render**: API + static web
- **MongoDB Atlas**: database
- **EmailJS**: OTP email
- **Google Apps Script**: KYC
- **OSRM**: routing
- **Nominatim**: geocoding
- **OpenFreeMap**: road data
- **OpenStreetMap**: backup tiles
- **Open-Meteo**: weather
- **GitHub Actions**: CI

</td>
</tr>
</table>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## 📲 Download

Get version 2 from the **[v2.0.0 release](https://github.com/priyanshusharan-cmd/ridify/releases/tag/v2.0.0)**. It takes the place of version 1 on your phone and keeps your account and rides. Version 1 stays available as [v1.0.0](https://github.com/priyanshusharan-cmd/ridify/releases/tag/v1.0.0) and on the [`release/1.x`](https://github.com/priyanshusharan-cmd/ridify/tree/release/1.x) branch. Each release is built by GitHub Actions from the tagged commit.

| Platform | File | How to install |
|---|---|---|
| Android | `Ridify-v2.0.0.apk` | Open the APK on your phone and allow *Install unknown apps* when prompted. |
| iOS | `Ridify-v2.0.0.ipa` | Unsigned build. Sideload it with [AltStore](https://altstore.io) or [Sideloadly](https://sideloadly.io) using your Apple ID, or build from source with Xcode. |
| Web | — | [ridify.onrender.com](https://ridify.onrender.com) |

`SHA256SUMS.txt` in each release lets you verify the files.

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## 🚀 Getting started

> **Prerequisites:** Node.js 20+, Flutter 3.x (Dart ≥ 3.11), a MongoDB database (local or [Atlas](https://www.mongodb.com/atlas)), and an Android/iOS device or emulator.

**1. Clone**

```bash
git clone https://github.com/priyanshusharan-cmd/ridify.git
cd ridify
```

**2. Backend**

```bash
cd backend
npm install
cp .env.example .env     # fill in the values below
npm run dev              # validates env, then starts on http://localhost:5001
```

**3. Frontend**

```bash
cd frontend
cp .env.example .env     # BACKEND_URL=http://10.0.2.2:5001 for the Android emulator
flutter pub get
flutter run
```

> 💡 On a physical phone, point `BACKEND_URL` at your computer's LAN IP. For release builds, pass it in with `--dart-define=BACKEND_URL=https://your-api.example.com`.

<details>
<summary><b>🔧 Backend environment variables</b></summary>

<br/>

| Variable | Required | Description |
|---|:---:|---|
| `PORT` | | HTTP port (default `5001`) |
| `MONGO_URI` | ✅ | MongoDB connection string |
| `JWT_SECRET` | ✅ | Access-token secret (64-byte hex) |
| `JWT_REFRESH_SECRET` | ✅ | Refresh-token secret, different from the above |
| `JWT_EXPIRES_IN` / `JWT_REFRESH_EXPIRES_IN` | | Token lifetimes (default `24h` / `7d`) |
| `ADMIN_EMAILS` | ✅ | Comma-separated admin accounts |
| `ADMIN_SECRET` | ✅ | Secret for admin operations |
| `ALLOWED_ORIGIN` | ✅ | CORS + Socket.IO origin (`*` for mobile-only) |
| `EMAILJS_SERVICE_ID` · `EMAILJS_TEMPLATE_ID` · `EMAILJS_PUBLIC_KEY` · `EMAILJS_PRIVATE_KEY` | ✅ | OTP email delivery |
| `GOOGLE_APPS_SCRIPT_URL` | ✅ | Apps Script endpoint for KYC uploads |
| `ALLOWED_EMAIL_DOMAIN` | | Limit sign-ups to one email domain |
| `BCRYPT_ROUNDS` · `MAX_FARE` · `SEARCH_RADIUS_DEFAULT_M` · `MIN_RIDE_DISTANCE_KM` … | | Tuning knobs, see `backend/.env.example` |

Generate a secret with:

```bash
node -e "console.log(require('crypto').randomBytes(64).toString('hex'))"
```

</details>

<details>
<summary><b>☁️ Deploy to Render (one blueprint)</b></summary>

<br/>

The root [`render.yaml`](render.yaml) sets up both services on Render's free tier:

| Service | Type | What it does |
|---|---|---|
| `ridify-backend` | Node web service | `npm ci` → `npm start`, health-checked on `/health` |
| `ridify` | Static site | `bash web-app/build.sh` compiles the Flutter web app against `BACKEND_URL` |

In Render, choose **New → Blueprint**, connect this repo, fill in the secret env vars, and set `ALLOWED_ORIGIN` on the backend to the static site's URL. See [`web-app/README.md`](web-app/README.md) for details.

</details>

<details>
<summary><b>📡 REST API reference</b></summary>

<br/>

| Area | Method & path | Purpose |
|---|---|---|
| Auth | `POST /api/auth/signup-otp-request` · `/register` | Email OTP sign-up |
| | `POST /api/auth/login` · `/login-otp-request` | Password or OTP login |
| | `POST /api/auth/refresh` · `/logout` | Token refresh / sign out |
| | `PATCH /api/auth/change-password` | Change password |
| | `GET /api/auth/user/:email/profile` · `POST /user/:email/upload-id` | Profile · KYC upload |
| Rides | `GET /api/rides/search` | Route-aware search |
| | `POST /api/rides` · `GET /api/rides/:id` | Offer / fetch a ride |
| | `PATCH /request` `/accept` `/decline` `/kick` `/arrive` `/board` `/dropoff` `/pay` `/start` `/end` `/cancel` | Lifecycle |
| | `POST /api/rides/:id/chat` | In-ride message |
| | `GET /api/rides/stats/driver` | Driver earnings |
| Admin | `GET /api/admin/stats` · `/users` · `/rides` · `/verifications/pending` | Dashboard data |
| | `POST /users/:id/ban` · `/unban` · `PATCH /users/:id/verify` · `/reject-verification` | Moderation & KYC |
| | `PATCH /rides/:id/cancel` · `DELETE /rides/:id` | Ride control |

</details>

<details>
<summary><b>🗂️ Project structure</b></summary>

<br/>

```
ridify/
├── backend/                 Node.js + Express 5 + Socket.IO API
│   ├── config/              db.js · socket.js (JWT handshake, rooms)
│   ├── controllers/         auth · ride · admin
│   ├── middleware/          authenticate · adminOnly
│   ├── models/              user · ride · OtpVerification
│   ├── routes/              /api/auth · /api/rides · /api/admin
│   └── utils/               rideHelpers (sweep-line) · jwt · otp · logger · validators
├── frontend/                Flutter app (Android · iOS · desktop)
│   └── lib/
│       ├── core/            ride_view · trip_plan · socket_service · constants
│       ├── screens/         opening · home · find/offer · live ride · chat · admin
│       ├── services/        api_client · auth · ride · location · weather …
│       └── ui/              film · road_map · when_sheet · motion · controls …
├── web-app/                 isolated Flutter-web build for Render
├── assets/screenshots/             the iPhone 18 Pro captures used below
├── render.yaml              one-click Render blueprint
└── USER_MANUAL.md           the full user guide
```

</details>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## 🔒 Security at a glance

<table>
<tr>
<td align="center" width="25%"><b>🧂 Hashed secrets</b><br/><sub>bcrypt passwords<br/>keyed OTP hashes, 5 tries</sub></td>
<td align="center" width="25%"><b>🎟️ Short-lived JWTs</b><br/><sub>separate access & refresh secrets<br/>verified on every socket</sub></td>
<td align="center" width="25%"><b>🚧 Rate limits</b><br/><sub>per account, login and OTP<br/>1 MB body cap</sub></td>
<td align="center" width="25%"><b>🧼 Clean input</b><br/><sub>field whitelists, validators<br/>server-side fare maths</sub></td>
</tr>
<tr>
<td align="center"><b>🪖 Helmet</b><br/><sub>secure HTTP headers</sub></td>
<td align="center"><b>🔐 CORS lock</b><br/><sub>only listed origins</sub></td>
<td align="center"><b>🔁 Optimistic locking</b><br/><sub>no double-booked seats</sub></td>
<td align="center"><b>🤖 CI checks</b><br/><sub>npm audit · secret scan<br/>flutter analyze · tests</sub></td>
</tr>
<tr>
<td align="center"><b>📍 Location gate</b><br/><sub>no GPS before the ride starts</sub></td>
<td align="center"><b>🎯 Targeted relay</b><br/><sub>driver → riders, rider → driver<br/>never broadcast</sub></td>
<td align="center"><b>👁️ Per-viewer data</b><br/><sub>riders never get each other's<br/>pickup or drop</sub></td>
<td align="center"><b>🚪 Member-only rooms</b><br/><sub>sockets checked against the ride</sub></td>
</tr>
</table>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## 📸 Screenshots

Every screen of version 2.0 on an **iPhone 18 Pro**, in full resolution. Expand a section to browse, and click a picture to see it full size.

<details>
<summary><strong>🎬 Opening & Account</strong></summary>

<br>

<h4 align="center">Opening &nbsp;·&nbsp; Log in</h4>

<p align="center">
<img src="assets/screenshots/splash.png" width="38%" alt="Opening"/>
&nbsp;&nbsp;
<img src="assets/screenshots/login.png" width="38%" alt="Log in"/>
</p>

<br>

<h4 align="center">Sign up &nbsp;·&nbsp; Account</h4>

<p align="center">
<img src="assets/screenshots/signup.png" width="38%" alt="Sign up"/>
&nbsp;&nbsp;
<img src="assets/screenshots/account.png" width="38%" alt="Account"/>
</p>

<br>

<h4 align="center">Get verified</h4>

<p align="center">
<img src="assets/screenshots/get-verified.png" width="38%" alt="Get verified"/>
</p>

<br>

</details>

<details>
<summary><strong>🏠 Home & Finding a Ride</strong></summary>

<br>

<h4 align="center">Home &nbsp;·&nbsp; Find a ride</h4>

<p align="center">
<img src="assets/screenshots/home.png" width="38%" alt="Home"/>
&nbsp;&nbsp;
<img src="assets/screenshots/find-a-ride.png" width="38%" alt="Find a ride"/>
</p>

<br>

<h4 align="center">Pick on the map &nbsp;·&nbsp; Date and time</h4>

<p align="center">
<img src="assets/screenshots/pick-on-map.png" width="38%" alt="Pick on the map"/>
&nbsp;&nbsp;
<img src="assets/screenshots/when.png" width="38%" alt="Date and time"/>
</p>

<br>

<h4 align="center">Available rides &nbsp;·&nbsp; Sort and filter</h4>

<p align="center">
<img src="assets/screenshots/available-rides.png" width="38%" alt="Available rides"/>
&nbsp;&nbsp;
<img src="assets/screenshots/sort-and-filter.png" width="38%" alt="Sort and filter"/>
</p>

<br>

<h4 align="center">No rides yet</h4>

<p align="center">
<img src="assets/screenshots/no-rides.png" width="38%" alt="No rides yet"/>
</p>

<br>

</details>

<details>
<summary><strong>🚗 Offering a Ride</strong></summary>

<br>

<h4 align="center">Offer a ride &nbsp;·&nbsp; SUV</h4>

<p align="center">
<img src="assets/screenshots/offer-a-ride.png" width="38%" alt="Offer a ride"/>
&nbsp;&nbsp;
<img src="assets/screenshots/offer-suv.png" width="38%" alt="SUV"/>
</p>

<br>

<h4 align="center">Bike &nbsp;·&nbsp; Ride detail</h4>

<p align="center">
<img src="assets/screenshots/offer-bike.png" width="38%" alt="Bike"/>
&nbsp;&nbsp;
<img src="assets/screenshots/ride-detail.png" width="38%" alt="Ride detail"/>
</p>

<br>

</details>

<details>
<summary><strong>🚦 Live Ride: Driver</strong></summary>

<br>

<h4 align="center">Before the start &nbsp;·&nbsp; Next stop</h4>

<p align="center">
<img src="assets/screenshots/before-start-driver.png" width="38%" alt="Before the start"/>
&nbsp;&nbsp;
<img src="assets/screenshots/live-driver-next-stop.png" width="38%" alt="Next stop"/>
</p>

<br>

<h4 align="center">At the pickup &nbsp;·&nbsp; At the drop</h4>

<p align="center">
<img src="assets/screenshots/live-driver-arrived.png" width="38%" alt="At the pickup"/>
&nbsp;&nbsp;
<img src="assets/screenshots/live-driver-drop-off.png" width="38%" alt="At the drop"/>
</p>

<br>

<h4 align="center">Collect &nbsp;·&nbsp; End ride</h4>

<p align="center">
<img src="assets/screenshots/collect.png" width="38%" alt="Collect"/>
&nbsp;&nbsp;
<img src="assets/screenshots/end-ride.png" width="38%" alt="End ride"/>
</p>

<br>

<h4 align="center">Nice drive &nbsp;·&nbsp; Riders</h4>

<p align="center">
<img src="assets/screenshots/finished-driver.png" width="38%" alt="Nice drive"/>
&nbsp;&nbsp;
<img src="assets/screenshots/riders.png" width="38%" alt="Riders"/>
</p>

<br>

</details>

<details>
<summary><strong>🧍 Live Ride: Rider</strong></summary>

<br>

<h4 align="center">Booked &nbsp;·&nbsp; On the way</h4>

<p align="center">
<img src="assets/screenshots/before-start-rider.png" width="38%" alt="Booked"/>
&nbsp;&nbsp;
<img src="assets/screenshots/live-rider-on-the-way.png" width="38%" alt="On the way"/>
</p>

<br>

<h4 align="center">Board now &nbsp;·&nbsp; On the road</h4>

<p align="center">
<img src="assets/screenshots/live-rider-board-now.png" width="38%" alt="Board now"/>
&nbsp;&nbsp;
<img src="assets/screenshots/live-rider-on-board.png" width="38%" alt="On the road"/>
</p>

<br>

<h4 align="center">You’ve arrived &nbsp;·&nbsp; Chat</h4>

<p align="center">
<img src="assets/screenshots/finished-rider.png" width="38%" alt="You’ve arrived"/>
&nbsp;&nbsp;
<img src="assets/screenshots/chat.png" width="38%" alt="Chat"/>
</p>

<br>

</details>

<details>
<summary><strong>📜 Rides & History</strong></summary>

<br>

<h4 align="center">Your rides &nbsp;·&nbsp; History</h4>

<p align="center">
<img src="assets/screenshots/your-rides.png" width="38%" alt="Your rides"/>
&nbsp;&nbsp;
<img src="assets/screenshots/history.png" width="38%" alt="History"/>
</p>

<br>

<h4 align="center">Who travelled</h4>

<p align="center">
<img src="assets/screenshots/who-travelled.png" width="38%" alt="Who travelled"/>
</p>

<br>

</details>

<details>
<summary><strong>🛡️ Admin Panel</strong></summary>

<br>

<h4 align="center">Overview &nbsp;·&nbsp; Users</h4>

<p align="center">
<img src="assets/screenshots/admin-overview.png" width="38%" alt="Overview"/>
&nbsp;&nbsp;
<img src="assets/screenshots/admin-users.png" width="38%" alt="Users"/>
</p>

<br>

<h4 align="center">One user &nbsp;·&nbsp; Rides</h4>

<p align="center">
<img src="assets/screenshots/admin-user.png" width="38%" alt="One user"/>
&nbsp;&nbsp;
<img src="assets/screenshots/admin-rides.png" width="38%" alt="Rides"/>
</p>

<br>

<h4 align="center">ID checks</h4>

<p align="center">
<img src="assets/screenshots/admin-verify.png" width="38%" alt="ID checks"/>
</p>

<br>

</details>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## 📖 User manual

<a href="USER_MANUAL.md"><picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/manual-light.svg"/><img src="assets/readme/manual.svg" alt="Read the Ridify User Manual" width="100%"/></picture></a>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

**Policies:** [Privacy policy](docs/PRIVACY_POLICY.md) · [Terms and conditions](docs/TERMS_AND_CONDITIONS.md)

## 📄 License

Copyright © 2026 Priyanshu Sharan. **All rights reserved.** The app is free to use. You may view the code and run it on your own computer to learn from it, but you may not reuse it, share copies of it or present it as your own work without written permission. See [LICENSE](LICENSE).

<br/>

<div align="center">

<img src="frontend/assets/icon.png" width="72" alt="Ridify icon"/>

**Ridify** · share the ride, split the fare.

Crafted with ❤️ by **Priyanshu Sharan**

[![LinkedIn](https://img.shields.io/badge/LinkedIn-Priyanshu_Sharan-000000?style=for-the-badge&logo=linkedin&logoColor=white&labelColor=1E1E1E)](https://www.linkedin.com/in/priyanshusharan/)
[![GitHub](https://img.shields.io/badge/GitHub-priyanshusharan--cmd-000000?style=for-the-badge&logo=github&logoColor=white&labelColor=1E1E1E)](https://github.com/priyanshusharan-cmd)

<sub>If Ridify helped or inspired you, a ⭐ on the repo means a lot.</sub>

</div>
