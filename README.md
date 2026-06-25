<div align="center">

<img src="frontend/assets/icon.png" alt="Ridify Logo" width="120"/>

# Ridify

### Real-time peer-to-peer ride-sharing & cost-splitting — built for everyone.

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Node.js](https://img.shields.io/badge/Node.js-20+-339933?logo=nodedotjs&logoColor=white)](https://nodejs.org)
[![Express](https://img.shields.io/badge/Express-5.x-000000?logo=express&logoColor=white)](https://expressjs.com)
[![MongoDB](https://img.shields.io/badge/MongoDB-7.x-47A248?logo=mongodb&logoColor=white)](https://www.mongodb.com)
[![Socket.IO](https://img.shields.io/badge/Socket.IO-4.8-010101?logo=socketdotio&logoColor=white)](https://socket.io)
[![License: All Rights Reserved](https://img.shields.io/badge/License-All_Rights_Reserved-yellow.svg)](LICENSE)

</div>

---

## Overview

Ridify is a **production-grade, real-time ride-sharing and cost-splitting application** that connects drivers and riders for shared journeys. With live map tracking, instant in-app messaging, transparent fare splitting, and a dedicated admin moderation layer, Ridify delivers a complete end-to-end mobility experience — from OTP-verified sign-up to trip completion.

Built with Flutter for mobile and Node.js + Express + MongoDB on the backend, Ridify features JWT authentication with silent refresh, Socket.IO-powered real-time updates, OpenStreetMap routing via OSRM, and a sweep-line capacity algorithm for optimal ride matching.

---

## ✨ Key Features

| Feature | Description |
|---|---|
| 🔐 **Secure Auth** | OTP-verified email sign-up, SHA-256 hashed OTPs, JWT + refresh token rotation |
| 🗺️ **Live Tracking** | Real-time driver and rider positions on an interactive flutter_map + OpenStreetMap |
| 🚗 **Ride Lifecycle** | Full state machine: `scheduled → started → boarding → inTransit → completed` |
| 💬 **In-app Chat** | Per-ride Socket.IO messaging between driver and all co-passengers |
| 💰 **Cost Splitting** | Automated fare calculation and equal cost-split across all confirmed riders |
| 🔍 **Smart Matching** | Sweep-line geometry algorithm for pickup/dropoff proximity matching |
| 👤 **KYC Verification** | Document upload via Google Drive integration with admin-side review |
| 🛡️ **Admin Panel** | Full user/ride management, ban controls, live ride monitoring, and stats dashboard |
| ⚡ **Real-time Events** | Ride requests, acceptances, boarding, drop-off, and chat — all over WebSocket |
| 🔒 **Production Security** | Helmet, rate limiting, input sanitisation, CORS locking, and optimistic locking |

---

## 🛠️ Tech Stack

### Frontend

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform mobile UI framework |
| Dart | Application language |
| Provider | Reactive state management |
| socket_io_client | WebSocket real-time communication |
| flutter_map | Interactive OpenStreetMap integration |
| geolocator | Device GPS & location permissions |
| flutter_secure_storage | Encrypted JWT token storage |
| http | REST API client |

### Backend

| Technology | Purpose |
|---|---|
| Node.js | Runtime environment |
| Express | HTTP framework |
| MongoDB | Primary database |
| Mongoose | ODM / schema validation |
| Socket.IO | Bidirectional real-time events |
| JSON Web Token | Authentication & authorisation |
| bcrypt | Password hashing |
| @turf/turf | Geospatial sweep-line calculations |
| Winston | Structured logging |
| Helmet | HTTP security headers |
| express-rate-limit | API abuse prevention |
| sanitize-html | XSS input sanitisation |

### External Services

| Service | Purpose |
|---|---|
| EmailJS | OTP & transactional email delivery |
| OSRM | Open-source route calculation engine |
| Nominatim | Geocoding and reverse geocoding |
| Google Apps Script | KYC document upload to Google Drive |

---

## 🏗️ System Architecture

```mermaid
graph TD
    %% Styling
    classDef client fill:#e1f5fe,stroke:#01579b,stroke-width:2px;
    classDef backend fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px;
    classDef db fill:#fff3e0,stroke:#e65100,stroke-width:2px;
    classDef external fill:#f3e5f5,stroke:#4a148c,stroke-width:2px;
    classDef socket fill:#ffebee,stroke:#c62828,stroke-width:2px;

    subgraph ClientLayer [📱 Client Layer]
        subgraph FlutterApp [Flutter Mobile App]
            UI[UI Components & Screens]
            State[Provider State Management]
            APIClient[API Client & Services]
            SocketClient[Socket.IO Client]
            LocalDB[(Secure Storage)]
            
            UI --> State
            State --> APIClient
            State --> SocketClient
            State --> LocalDB
        end
        Admin[Admin Web Interface]
    end

    subgraph BackendLayer [⚙️ Node.js + Express + Socket.IO Server]
        REST[Express REST API]
        WSS[Socket.IO Server]
        
        subgraph Controllers [Controllers & Business Logic]
            AuthCtrl[Auth Controller<br/>JWT & KYC]
            RideCtrl[Ride Controller<br/>Sweep-line Matching]
            AdminCtrl[Admin Controller]
        end
        
        subgraph SocketServices [Real-time Events]
            SocketManager[Socket Manager<br/>Rooms: 'ride:rideId']
            ChatService[Chat Events]
            LiveTracking[Live Location Updates]
        end
        
        REST --> AuthCtrl
        REST --> RideCtrl
        REST --> AdminCtrl
        
        WSS --> SocketManager
        SocketManager --> ChatService
        SocketManager --> LiveTracking
    end

    subgraph DataLayer [🗄️ Database Layer]
        MongoDB[(MongoDB Atlas)]
        UserColl[Users Collection]
        RideColl[Rides Collection]
        OTPColl[OTP Verifications<br/>TTL Index]
        
        MongoDB --- UserColl
        MongoDB --- RideColl
        MongoDB --- OTPColl
    end

    subgraph ExternalLayer [🌐 External Services]
        OSRM[OSRM<br/>Routing Engine]
        Nominatim[Nominatim<br/>Geocoding]
        EmailJS[EmailJS<br/>OTP Delivery]
        GScript[Google Apps Script<br/>KYC Drive Storage]
    end

    %% Connections
    APIClient -->|HTTPS REST| REST
    Admin -->|HTTPS REST| REST
    SocketClient <-->|WebSocket| WSS

    AuthCtrl --> OTPColl
    AuthCtrl --> UserColl
    RideCtrl --> RideColl
    RideCtrl --> UserColl
    AdminCtrl --> UserColl
    AdminCtrl --> RideColl
    
    LiveTracking --> RideColl
    ChatService --> RideColl
    
    RideCtrl -->|Calculate Distance/Time| OSRM
    APIClient -->|Reverse Geocoding| Nominatim
    AuthCtrl -->|Send OTP| EmailJS
    AuthCtrl -->|Upload KYC| GScript

    %% Apply Classes
    class FlutterApp,Admin client;
    class REST,WSS,Controllers,SocketServices backend;
    class MongoDB,UserColl,RideColl,OTPColl db;
    class OSRM,Nominatim,EmailJS,GScript external;
    class SocketClient,WSS,SocketManager socket;
```

---

## 🚀 Installation & Setup

### Prerequisites

- **Node.js** v20 or higher
- **npm** v9 or higher
- **Flutter SDK** 3.x — [Flutter install guide](https://docs.flutter.dev/get-started/install)
- **MongoDB** 7.x — local instance or [MongoDB Atlas](https://www.mongodb.com/atlas)
- **Android** device or emulator (iOS support planned)

---

### 1. Clone the Repository

```bash
git clone https://github.com/your-username/ridify.git
cd ridify
```

---

### 2. Backend Setup

```bash
cd backend
npm install
cp .env.example .env
# Fill in your .env values — see the Environment Variables section below
node server.js
```

The server starts on `http://localhost:3000` by default.

---

### 3. Frontend Setup

```bash
cd frontend
flutter pub get
```

Create a `.env` file in the `frontend/` directory:

```env
BASE_URL=http://10.0.2.2:3000     # Android emulator pointing to host localhost
# BASE_URL=http://<your-lan-ip>:3000  # Physical device on the same network
```

Run the app:

```bash
flutter run
```

---

## 🔧 Environment Variables

Copy `backend/.env.example` to `backend/.env` and fill in each value.

### Server

| Variable | Description | Example |
|---|---|---|
| `PORT` | HTTP server port | `3000` |
| `NODE_ENV` | Runtime environment | `development` |
| `ALLOWED_ORIGINS` | CORS whitelist (comma-separated) | `http://localhost:3000` |

### Database

| Variable | Description | Example |
|---|---|---|
| `MONGODB_URI` | MongoDB connection string | `mongodb://localhost:27017/ridify` |

### Authentication

| Variable | Description | How to Generate |
|---|---|---|
| `JWT_SECRET` | Access token signing secret | `node -e "console.log(require('crypto').randomBytes(64).toString('hex'))"` |
| `JWT_REFRESH_SECRET` | Refresh token signing secret | `node -e "console.log(require('crypto').randomBytes(64).toString('hex'))"` |
| `JWT_EXPIRY` | Access token TTL | `15m` |
| `JWT_REFRESH_EXPIRY` | Refresh token TTL | `7d` |

### Email (EmailJS)

| Variable | Description |
|---|---|
| `EMAILJS_SERVICE_ID` | Your EmailJS service ID |
| `EMAILJS_TEMPLATE_ID` | OTP email template ID |
| `EMAILJS_PUBLIC_KEY` | EmailJS public API key |
| `EMAILJS_PRIVATE_KEY` | EmailJS private API key |

### KYC Storage (Google Apps Script)

| Variable | Description |
|---|---|
| `GOOGLE_SCRIPT_URL` | Deployed Apps Script web app URL |

### Routing (OSRM)

| Variable | Description | Default |
|---|---|---|
| `OSRM_URL` | OSRM instance base URL | `http://router.project-osrm.org` |

---

## 📸 Screenshots

<details>
<summary><strong>🎬 Onboarding & Auth</strong></summary>

<br>

#### Splash Screen

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/splashScreenLightGIF.gif" width="220"/> | <img src="frontend/assets/screenshots/splashScreenDarkGIF.gif" width="220"/> |
<br>

#### Login

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/loginScreenLight.png" width="220"/> | <img src="frontend/assets/screenshots/loginScreenDark.png" width="220"/> |
<br>

#### Sign Up

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/signupScreenLight.png" width="220"/> | <img src="frontend/assets/screenshots/signupScreenDark.png" width="220"/> |
<br>



</details>

<details>
<summary><strong>🏠 Home & Ride Discovery</strong></summary>

<br>

#### Home Screen

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/homeScreenLightGIF.gif" width="220"/> | <img src="frontend/assets/screenshots/homeScreenDarkGIF.gif" width="220"/> |
<br>

#### Offer a Ride

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/offerRideLight.png" width="220"/> | <img src="frontend/assets/screenshots/offerRideDark.png" width="220"/> |
<br>

#### Location Picker

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/locationPickerScreenLight.png" width="220"/> | <img src="frontend/assets/screenshots/locationPickerScreenDark.png" width="220"/> |
<br>

#### Find a Ride

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/findRIdeLight.png" width="220"/> | <img src="frontend/assets/screenshots/findRideDark.png" width="220"/> |
<br>

#### Available Rides

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/availableRidesScreenLight.png" width="220"/> | <img src="frontend/assets/screenshots/availableRidesScreenDark.png" width="220"/> |
<br>

#### Filters

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/filtersPopupLight.png" width="220"/> | <img src="frontend/assets/screenshots/filtersPopupDark.png" width="220"/> |
<br>



</details>

<details>
<summary><strong>📋 Activity & Ride Details</strong></summary>

<br>

#### Activity Screen

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/activityScreenLight.png" width="220"/> | <img src="frontend/assets/screenshots/activityScreenDark.png" width="220"/> |
<br>

#### Ride Details

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/rideDetailScreenLight.png" width="220"/> | <img src="frontend/assets/screenshots/rideDetailScreenDark.png" width="220"/> |
<br>



</details>

<details>
<summary><strong>🚦 Live Ride Tracking</strong></summary>

<br>

#### Driver — Ride Started

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/liveRideScreenDriver1Light.png" width="220"/> | <img src="frontend/assets/screenshots/liveRideScreenDriver1Dark.png" width="220"/> |
<br>

#### Rider — Waiting for Pickup

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/liveRideScreenRider1Light.png" width="220"/> | <img src="frontend/assets/screenshots/liveRideScreenRider1Dark.png" width="220"/> |
<br>

#### Driver — At Boarding Point

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/liveRideScreenDriver2Light.png" width="220"/> | <img src="frontend/assets/screenshots/liveRideScreenDriver2Dark.png" width="220"/> |
<br>

#### Rider — Driver Arrived

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/liveRideScreenRider2Light.png" width="220"/> | <img src="frontend/assets/screenshots/liveRideScreenRider2Dark.png" width="220"/> |
<br>

#### Driver — Rider Boarded

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/liveRideScreenDriver3Light.png" width="220"/> | <img src="frontend/assets/screenshots/liveRideScreenDriver3Dark.png" width="220"/> |
<br>

#### Rider — In Transit

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/liveRideScreenRider3Light.png" width="220"/> | <img src="frontend/assets/screenshots/liveRideScreenRider3Dark.png" width="220"/> |
<br>

#### In-app Chat

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/chatScreenLight.png" width="220"/> | <img src="frontend/assets/screenshots/chatScreenDark.png" width="220"/> |
<br>

#### Driver — Trip Complete

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/driverCompletionScreenLight.png" width="220"/> | <img src="frontend/assets/screenshots/driverCompletionScreenDark.png" width="220"/> |
<br>

#### Rider — Trip Complete

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/riderCompletionScreenLight.png" width="220"/> | <img src="frontend/assets/screenshots/riderCompletionScreenDark.png" width="220"/> |
<br>



</details>

<details>
<summary><strong>📜 History & Profile</strong></summary>

<br>

#### Ride History

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/historyScreenLight.png" width="220"/> | <img src="frontend/assets/screenshots/historyScreenDark.png" width="220"/> |
<br>

#### Co-Passengers

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/passengersTravelledPopupLight.png" width="220"/> | <img src="frontend/assets/screenshots/passengersTravelledPopupDark.png" width="220"/> |
<br>

#### Profile

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/profileScreenLight.png" width="220"/> | <img src="frontend/assets/screenshots/profileScreenDark.png" width="220"/> |
<br>



</details>

<details>
<summary><strong>🛡️ Admin Panel</strong></summary>

<br>

#### Admin Dashboard

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/adminDashboardLight.png" width="220"/> | <img src="frontend/assets/screenshots/adminDashboardDark.png" width="220"/> |
<br>

#### Admin — Users

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/adminUsersLight.png" width="220"/> | <img src="frontend/assets/screenshots/adminUsersDark.png" width="220"/> |
<br>

#### Admin — User Actions

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/userPopupLight.png" width="220"/> | <img src="frontend/assets/screenshots/userPopupDark.png" width="220"/> |
<br>

#### Admin — Active Rides

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/adminRidesLight.png" width="220"/> | <img src="frontend/assets/screenshots/adminRidesDark.png" width="220"/> |
<br>

#### Admin — KYC Verification

| Light | Dark |
|:---:|:---:|
| <img src="frontend/assets/screenshots/adminVerifyLight.png" width="220"/> | <img src="frontend/assets/screenshots/adminVerifyDark.png" width="220"/> |
<br>



</details>

---



## 📄 License

Copyright © 2026 Priyanshu Sharan. **All rights reserved.** The app is free to use. You may view the code and run it on your own computer to learn from it, but you may not reuse it, share copies of it or present it as your own work without written permission. See [LICENSE](LICENSE).

---

<div align="center">

Crafted with ❤️ by Priyanshu Sharan

</div>
