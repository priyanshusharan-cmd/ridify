<div align="center">

<picture><source media="(prefers-color-scheme: light)" srcset="assets/manual/hero-light.svg"/><img src="assets/manual/hero.svg" alt="Ridify — Comprehensive User Manual, version 2.0" width="100%"/></picture>

<br/>

[![Back to README](https://img.shields.io/badge/←_BACK_TO-README-000000?style=for-the-badge&logo=github&logoColor=white&labelColor=1E1E1E)](README.md)
[![Live Demo](https://img.shields.io/badge/LIVE_DEMO-ridify.onrender.com-000000?style=for-the-badge&logo=render&logoColor=white&labelColor=1E1E1E)](https://ridify.onrender.com)
[![Version](https://img.shields.io/badge/MANUAL-v2.0_·_December_2026-000000?style=for-the-badge&labelColor=1E1E1E)](#appendix-i-version-history)

**Ridify — Comprehensive User Manual** · Version 2.0 · December 2026<br/>
<sub>Real-time peer-to-peer ride-sharing & cost-splitting — built for everyone.</sub>

<a href="#part-i-quick-start-guide-5-minutes"><b>Quick start</b></a> &nbsp;·&nbsp; <a href="#part-ii-detailed-user-guide"><b>User guide</b></a> &nbsp;·&nbsp; <a href="#part-iii-riders-handbook"><b>Rider's handbook</b></a> &nbsp;·&nbsp; <a href="#part-iv-drivers-handbook"><b>Driver's handbook</b></a> &nbsp;·&nbsp; <a href="#part-v-communication--social"><b>Chat &amp; social</b></a> &nbsp;·&nbsp; <a href="#part-vi-administration"><b>Administration</b></a> &nbsp;·&nbsp; <a href="#part-vii-technical-deep-dive"><b>Technical deep dive</b></a> &nbsp;·&nbsp; <a href="#part-viii-policies--legal"><b>Policies &amp; legal</b></a> &nbsp;·&nbsp; <a href="#part-ix-reference"><b>Reference</b></a>

</div>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

> [!NOTE]
> **About this manual**
>
> This document is the single authoritative reference for every feature, workflow, and technical detail in the Ridify application. It is structured so that **casual users** can jump straight to the [Quick-Start Guide](#part-i-quick-start-guide-5-minutes) and start using the app immediately, while **power users, developers, and administrators** can find exhaustive technical detail in the later parts.<br><br>The pictures show version 2.0 on an iPhone 18 Pro. For version 1, read [this manual on the `release/1.x` branch](https://github.com/priyanshusharan-cmd/ridify/blob/release/1.x/USER_MANUAL.md).

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Table of Contents

<table>
<tr><td align="center" width="33%"><a href="#part-i-quick-start-guide-5-minutes"><b>⚡ Part I</b></a><br/><b>Quick start</b><br/><sub>5-minute setup</sub></td><td align="center" width="33%"><a href="#part-ii-detailed-user-guide"><b>📘 Part II</b></a><br/><b>User guide</b><br/><sub>Ch. 1–5</sub></td><td align="center" width="33%"><a href="#part-iii-riders-handbook"><b>🧍 Part III</b></a><br/><b>Rider's handbook</b><br/><sub>Ch. 6–10</sub></td></tr>
<tr><td align="center" width="33%"><a href="#part-iv-drivers-handbook"><b>🚗 Part IV</b></a><br/><b>Driver's handbook</b><br/><sub>Ch. 11–15</sub></td><td align="center" width="33%"><a href="#part-v-communication--social"><b>💬 Part V</b></a><br/><b>Chat &amp; social</b><br/><sub>Ch. 16–18</sub></td><td align="center" width="33%"><a href="#part-vi-administration"><b>🛡️ Part VI</b></a><br/><b>Administration</b><br/><sub>Ch. 19–23</sub></td></tr>
<tr><td align="center" width="33%"><a href="#part-vii-technical-deep-dive"><b>⚙️ Part VII</b></a><br/><b>Technical deep dive</b><br/><sub>Ch. 24–32</sub></td><td align="center" width="33%"><a href="#part-viii-policies--legal"><b>⚖️ Part VIII</b></a><br/><b>Policies &amp; legal</b><br/><sub>Ch. 33–36</sub></td><td align="center" width="33%"><a href="#part-ix-reference"><b>📚 Part IX</b></a><br/><b>Reference</b><br/><sub>Ch. 37–40 · Appendices</sub></td></tr>
</table>

<details>
<summary><b>📑 Full chapter list</b></summary>

### Part I — Quick-Start Guide
1. [Quick-Start Guide (5 minutes)](#part-i-quick-start-guide-5-minutes)

### Part II — Detailed User Guide
2. [Introduction to Ridify](#chapter-1-introduction-to-ridify)
3. [Installation & Device Requirements](#chapter-2-installation--device-requirements)
4. [Account Registration & Authentication](#chapter-3-account-registration--authentication)
5. [Your Profile & Identity Verification (KYC)](#chapter-4-your-profile--identity-verification-kyc)
6. [The Home Screen — Your Command Center](#chapter-5-the-home-screen--your-command-center)

### Part III — Rider's Handbook
7. [Finding a Ride](#chapter-6-finding-a-ride)
8. [Browsing & Filtering Available Rides](#chapter-7-browsing--filtering-available-rides)
9. [Joining a Ride & Cost-Splitting](#chapter-8-joining-a-ride--cost-splitting)
10. [The Live Ride Experience (Rider Perspective)](#chapter-9-the-live-ride-experience-rider-perspective)
11. [Trip Completion & Payment (Rider)](#chapter-10-trip-completion--payment-rider)

### Part IV — Driver's Handbook
12. [Offering a Ride](#chapter-11-offering-a-ride)
13. [Managing Join Requests](#chapter-12-managing-join-requests)
14. [Starting & Managing the Trip](#chapter-13-starting--managing-the-trip)
15. [Trip Completion & Earnings (Driver)](#chapter-14-trip-completion--earnings-driver)
16. [Driver Statistics Dashboard](#chapter-15-driver-statistics-dashboard)

### Part V — Communication & Social
17. [In-App Chat System](#chapter-16-in-app-chat-system)
18. [Your Rides & Ride History](#chapter-17-your-rides--ride-history)
19. [Who Travelled](#chapter-18-who-travelled)

### Part VI — Administration
20. [Admin Panel Overview](#chapter-19-admin-panel-overview)
21. [User Management & Moderation](#chapter-20-user-management--moderation)
22. [Ride Monitoring & Force Controls](#chapter-21-ride-monitoring--force-controls)
23. [KYC Document Verification Workflow](#chapter-22-kyc-document-verification-workflow)
24. [Platform Statistics Dashboard](#chapter-23-platform-statistics-dashboard)

### Part VII — Technical Deep Dive
25. [System Architecture Overview](#chapter-24-system-architecture-overview)
26. [Authentication & Token System](#chapter-25-authentication--token-system)
27. [Database Schema Reference](#chapter-26-database-schema-reference)
28. [The Ride Lifecycle State Machine](#chapter-27-the-ride-lifecycle-state-machine)
29. [The Sweep-Line Matching Algorithm](#chapter-28-the-sweep-line-matching-algorithm)
30. [Real-Time Communication (Socket.IO)](#chapter-29-real-time-communication-socketio)
31. [REST API Reference](#chapter-30-rest-api-reference)
32. [Security Architecture](#chapter-31-security-architecture)
33. [Rate Limiting & Abuse Prevention](#chapter-32-rate-limiting--abuse-prevention)

### Part VIII — Policies & Legal
34. [Terms of Service](#chapter-33-terms-of-service)
35. [Privacy Policy](#chapter-34-privacy-policy)
36. [Community Guidelines](#chapter-35-community-guidelines)
37. [Data Retention & Deletion](#chapter-36-data-retention--deletion)

### Part IX — Reference
38. [Troubleshooting Guide](#chapter-37-troubleshooting-guide)
39. [Frequently Asked Questions (FAQ)](#chapter-38-frequently-asked-questions-faq)
40. [Glossary of Terms](#chapter-39-glossary-of-terms)
41. [Contact & Support](#chapter-40-contact--support)

</details>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>


<picture><source media="(prefers-color-scheme: light)" srcset="assets/manual/part-1-light.svg"/><img src="assets/manual/part-1.svg" width="100%" alt="Part I"/></picture>

# Part I: Quick-Start Guide (5 minutes)

> [!TIP]
> **This section is designed for users who want to get on the road immediately.** Read this, and you'll be sharing rides within minutes. For in-depth explanations of every feature, see Parts II through IX.

### For Riders — Find a Ride in 4 Steps

| Step | What to Do |
|------|------------|
| **1. Sign up** | Open Ridify → **Create an account** → fill in your name, age, email and password → **Send code** → type the 6 digits from your email → **Create account**. |
| **2. Search** | On Home, tap **Where to?** → type or pick your drop → check your pickup, date, time and seats → **Search rides**. |
| **3. Ask to join** | Tap a ride to see the route, the driver and **your** fare → ask to join → wait for the driver to say yes. |
| **4. Ride** | When the driver starts, watch the car come to you → tap **I’m in the car** → at your drop, pay the driver and tap **I’ve paid**. |

### For Drivers — Offer a Ride in 4 Steps

| Step | What to Do |
|------|------------|
| **1. Get verified** (optional) | **Account** → **Get verified** → choose a photo of your ID → wait for an admin to approve it. |
| **2. Offer** | On Home, tap **Offer a ride** → pick your vehicle, route, date, time, kind of ride, empty seats and price → **Offer ride**. |
| **3. Say yes** | Open the ride under **Rides** → accept or decline each request. |
| **4. Drive** | **Start ride** → **I’ve arrived** → **… is in** → **Drop off …** → **I’ve got ₹…** → **Finish ride**. The big button always shows the next step. |

**That's it!** For everything else — chat, history, admin tools, how the algorithm works — keep reading.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>


<picture><source media="(prefers-color-scheme: light)" srcset="assets/manual/part-2-light.svg"/><img src="assets/manual/part-2.svg" width="100%" alt="Part II"/></picture>

# Part II: Detailed User Guide

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 1: Introduction to Ridify

### 1.1 What is Ridify?

Ridify is a **production-grade, real-time ride-sharing and cost-splitting application** that connects drivers who have empty seats with riders heading in the same direction. Unlike traditional ride-hailing services (where a dedicated driver picks you up), Ridify is **peer-to-peer** — meaning any user can both offer and find rides.

The core philosophy is simple: if you're already driving somewhere, why not share the ride and split the cost? This reduces individual travel expenses, decreases traffic congestion, and lowers carbon emissions.

### 1.2 What Makes Ridify Different?

| Feature | How Ridify Does It |
|---------|-------------------|
| **Real-Time Tracking** | Live GPS tracking of the driver on a clean grey map drawn from OpenStreetMap data, updated about every 1.5 seconds over a WebSocket. |
| **Smart Route Matching** | A sweep-line geometry algorithm analyzes the driver's entire route polyline to find riders whose pickup and drop-off points fall along the path — not just a simple "point A to point B" match. |
| **Fair Cost Splitting** | Fares are calculated proportionally based on the distance each rider actually travels along the driver's route. If you're only riding half the route, you pay roughly half the fare. |
| **Flexible Capacity** | The sweep-line algorithm allows different riders to occupy the same seat on different segments of the route. A rider who gets off at Point B frees a seat for another rider who boards at Point B. |
| **Instant Communication** | Built-in per-ride group chat via Socket.IO — no need to exchange phone numbers. |
| **Verified Community** | KYC verification with government ID upload, admin review, and ban controls. |
| **Admin Oversight** | A full administrative panel for platform moderators to monitor rides, manage users, and review verification documents. |

### 1.3 Key Concepts

Before diving into the app, it helps to understand these core concepts:

**Roles:**
- **Rider** — A user who is looking for a ride. Riders search for available rides, request to join, and contribute to the fare.
- **Driver** — A user who offers a ride. Drivers set the route, vehicle type, number of seats, departure time, and the total fare for the full journey.
- **Co-Passenger** — Once a rider is accepted by a driver, they become a co-passenger. All accepted riders on the same trip are co-passengers of each other.
- **Admin** — A platform moderator with elevated access. Admins can manage users, monitor active rides, verify identity documents, and enforce community guidelines.

**Ride Terminology:**
- **Route Path** — The complete polyline of GPS coordinates representing the driver's planned journey from start to finish. This is generated using the OSRM (Open Source Routing Machine) when the driver creates a ride.
- **Segment** — A portion of the route path. When a rider joins a ride, they occupy a specific segment defined by their pickup index (where they board) and drop-off index (where they exit).
- **Fare Split** — The proportional share of the total fare that each rider pays, based on the fraction of the total route distance they are traveling.
- **Sweep-Line** — The algorithm Ridify uses to check seat availability. Rather than just counting total passengers, it analyzes which seats are occupied at every point along the route, allowing overlapping segments as long as the vehicle's physical capacity is never exceeded.

**Ride Statuses:**
- `available` — The ride is published and open for requests.
- `accepted` — At least one rider has been accepted.
- `full` — Every seat on every segment of the route is occupied.
- `started` — The driver has begun the journey.
- `completed` — The trip is finished and all passengers have been dropped off.
- `cancelled` — The ride has been cancelled by the driver, admin, or system.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 2: Installation & Device Requirements

### 2.1 Supported Platforms

| Platform | Version 2.0 |
|----------|-------------|
| Android | ✅ APK in the [v2.0.0 release](https://github.com/priyanshusharan-cmd/ridify/releases/tag/v2.0.0) |
| iPhone | ✅ Unsigned IPA in the same release, to sideload or build with Xcode |
| Web | ✅ [ridify.onrender.com](https://ridify.onrender.com) |

### 2.2 Minimum Device Requirements

| Requirement | Specification |
|-------------|--------------|
| Operating System | Android 10.0 (API 29) or higher, or a current version of iOS |
| RAM | 2 GB minimum, 4 GB recommended |
| Storage | 250 MB free space. The films in the app take about 45 MB of that. |
| GPS | Required — high-accuracy mode recommended |
| Internet | Active Wi-Fi or mobile data connection required |
| Google Play Services | Required for location services |

### 2.3 Permissions Required

Ridify asks for a permission only when something needs it:

| Permission | Why It's Needed |
|-----------|----------------|
| **Location** | To start from where you are, and for live tracking once a ride has started. |
| **Location in the background** | So a driver's position keeps reaching the riders while a navigation app is open or the screen is off. |
| **Photos** (optional) | To choose the photo of your ID when you ask to be verified. |

### 2.4 Installing the App

**Android:** download `Ridify-v2.0.0.apk` from the [release](https://github.com/priyanshusharan-cmd/ridify/releases/tag/v2.0.0), open it and allow *Install unknown apps*.

**iPhone:** sideload `Ridify-v2.0.0.ipa` with [AltStore](https://altstore.io) or [Sideloadly](https://sideloadly.io), or build it from source with Xcode.

Version 2 takes the place of version 1. Your account, rides and history stay the same, because both versions use the same server.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 3: Account Registration & Authentication

<table>
<tr><td align="center" width="33%"><img src="assets/screenshots/splash.png" width="100%" alt="Opening"/><br/><sub><b>Opening</b></sub></td><td align="center" width="33%"><img src="assets/screenshots/login.png" width="100%" alt="Log in"/><br/><sub><b>Log in</b></sub></td><td align="center" width="33%"><img src="assets/screenshots/signup.png" width="100%" alt="Sign up"/><br/><sub><b>Sign up</b></sub></td></tr>
</table>

### 3.1 How Ridify Authentication Works

Ridify uses a **dual authentication system** combining traditional passwords with One-Time Passwords (OTPs) for enhanced security:

- **Sign-Up:** Requires email, name, password, and a one-time OTP for email verification.
- **Login:** Supports both password-based login and passwordless OTP-based login.
- **Session Management:** After logging in, Ridify issues a short-lived JWT access token and a long-lived refresh token (7 days). The app silently refreshes your access token in the background — you should rarely need to log in again.
- **Token Storage:** All tokens are stored in encrypted device storage using `flutter_secure_storage`, ensuring they cannot be accessed by other apps on your device.

### 3.2 Creating a New Account (Sign Up)

1. Open Ridify. The film plays, then the log in form slides up underneath it.
   - The server sleeps when nobody uses it. The opening then says **Connecting to server** and goes on by itself, usually within a minute. If it can't be reached, tap **Try again**.
2. Tap **Create an account**. You stay on the same page, and anything you typed is kept.
3. Fill in your **full name**, **age**, **email** and a **password** of at least 8 characters.
   - If sign-ups are limited to certain email domains, use an address from one of them.
4. Tap **Send code**. A 6-digit code arrives by email and works for **10 minutes**.
5. Type the code and tap **Create account**. You go straight to Home.

### 3.3 Logging In

#### With your password
1. Type your **email** and **password**. The eye shows what you typed.
2. Tap **Log in**.

#### With a code
1. Type your **email** and choose **Email code**.
2. Tap **Send code** and type the 6 digits from your email. The code works for 10 minutes.
3. Tap **Log in**.

**Security Notes:**
- After 5 incorrect OTP attempts, the OTP is invalidated and you must request a new one.
- If your account has been **banned** by an admin, you will see a "Your account has been suspended" message and will not be able to log in.

### 3.4 Changing Your Password

1. Open **Account** and tap **Password**.
2. Type your **current password** and a **new password** of at least 8 characters.
3. Tap **Change password**.

This signs you out on every other device.

### 3.5 Logging Out

Open **Account** → **Log out**, and confirm. The server stops accepting your session, and the app forgets your tokens.

### 3.6 Session Expiry & Silent Refresh

- Your access token expires after a while.
- When it expires, the app automatically sends your refresh token to `/api/auth/refresh` to obtain a new access token.
- This process is completely invisible to you — you don't need to do anything.
- Your refresh token is valid for **7 days**. If you don't open the app for more than 7 days, you'll need to log in again.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 4: Your Profile & Identity Verification (KYC)

<p align="center"><img src="assets/screenshots/account.png" width="32%" alt="Account"/>&nbsp;&nbsp;<img src="assets/screenshots/get-verified.png" width="32%" alt="Get verified"/><br/><sub><b>Account</b> · <b>Get verified</b></sub></p>

### 4.1 Viewing and Editing Your Profile

Open the **Account** tab. Tap a line with a pencil to change it:

| Field | Editable? | Details |
|-------|----------|---------|
| **Full Name** | ✅ Yes | Tap to update. Max 200 characters. Your name is displayed to co-passengers and drivers. |
| **Age** | ✅ Yes | Optional. Max 3 digits. |
| **Email** | ❌ No | Your email serves as your unique identifier across the platform and cannot be changed. |
| **Verification Status** | ❌ No (managed by admin) | Shows `Not Verified`, `Pending`, or `Verified`. |

When you update your name, the change is **automatically cascaded** to all your active rides, chat messages, and rider detail records. Other users will see your updated name immediately.

### 4.2 Understanding KYC Verification

KYC (Know Your Customer) is an identity verification process that enhances trust and safety within the Ridify community. While it's not required to use the app as a rider, KYC verification builds trust with drivers and co-passengers.

### 4.3 Verification Statuses Explained

| Status | In the app | What It Means |
|--------|-------|--------------|
| **Not verified** (`none`) | A **Get verified** button | You haven't sent an ID. You can still use everything. |
| **Waiting** (`pending`) | Shown as being checked | An admin still has to look at your ID. |
| **Verified** (`verified`) | A green tick next to your name | An admin approved your ID, and others can see it. |

### 4.4 Submitting Your Identity Document

1. Open **Account** → **Get verified**.
2. Tap **Choose a photo** and pick a photo of a valid, government-issued identification document. Acceptable documents include:
   - Driver's License
   - Passport
   - National ID Card
   - University/College ID (if configured by your organization)
3. Ensure the photo is:
   - **Clear and well-lit** — all text must be readable.
   - **Complete** — all four corners of the document must be visible.
   - **Not expired** — the document must be currently valid.
4. Send it.

**Behind the scenes:**
- Your verification status is immediately set to `pending`.
- The document image is converted to Base64 and uploaded from the backend server to **Google Drive** via a Google Apps Script webhook.
- If the upload fails (e.g., network error), your status is reset to `none` and you can retry.
- The admin panel shows your submission in the **Pending Verifications** queue.

### 4.5 What Happens After Submission?

- An admin will review your document from the Admin Panel.
- If **approved**, your verification status changes to `verified` and a green badge appears next to your name in ride cards and detail screens. This status is also cascaded to all your active rides.
- If **rejected** (e.g., blurry photo, expired document), your status returns to `none` with your `idUrl` cleared. You can upload a new document.

### 4.6 Deleting Your Account

1. Open **Account** → **Delete account**.
2. Read the warning and confirm.
3. **What happens:**
   - Your user record is permanently deleted from the database.
   - All active rides where you are the driver are automatically **cancelled**.
   - All co-passengers and pending requesters on those rides are notified in real-time via Socket.IO.
   - Your pending requests on other users' rides are automatically removed.
   - This action is **irreversible**.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 5: The Home Screen — Your Command Center

<p align="center"><img src="assets/screenshots/home.webp" width="32%" alt="Home, pulled down to refresh"/>&nbsp;&nbsp;<img src="assets/screenshots/home.png" width="32%" alt="Home"/><br/><sub><b>Home, pulled down to refresh</b> · <b>Home</b></sub></p>

Home puts one big question first: **Where to?** Under it are your next ride, **Offer a ride**, and what you have earned and spent.

### 5.1 Navigation Structure

| Tab | What's there |
|-----|---------|
| **Home** | Where to?, your next or running ride, Offer a ride, earned and spent. |
| **Rides** | Everything that is still to come or happening now. A badge shows how many people are waiting for your answer. |
| **History** | Finished and cancelled rides. |
| **Account** | Your name, age, password and verification. Admins also find the admin panel here. |

**Pull down** on Home, Rides, History or a list of rides to refresh. On Home the car drives off while Ridify checks, and brakes as soon as the answer is in. If there's no connection, a card says so and offers **Try again**.

### 5.2 Look and Motion

Version 2.0 has one light, black-and-white look. A dark one is planned.

If you turn on **Reduce Motion**, the films are replaced by still pictures and pages fade instead of sliding. In **Low Power Mode** only the opening and Home still move.

### 5.3 Real-Time Connectivity

As soon as you open the Home Screen, the app establishes a **WebSocket connection** (Socket.IO) to the Ridify backend. This connection:
- Authenticates using your JWT token.
- Automatically joins you to rooms for all your active rides.
- Listens for real-time updates: new ride requests, acceptances, status changes, chat messages, and location updates.
- Reconnects automatically if your internet drops temporarily.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>


<picture><source media="(prefers-color-scheme: light)" srcset="assets/manual/part-3-light.svg"/><img src="assets/manual/part-3.svg" width="100%" alt="Part III"/></picture>

# Part III: Rider's Handbook

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 6: Finding a Ride

<table>
<tr><td align="center" width="33%"><img src="assets/screenshots/find-a-ride.png" width="100%" alt="Find a ride"/><br/><sub><b>Find a ride</b></sub></td><td align="center" width="33%"><img src="assets/screenshots/pick-on-map.png" width="100%" alt="Pick on the map"/><br/><sub><b>Pick on the map</b></sub></td><td align="center" width="33%"><img src="assets/screenshots/when.png" width="100%" alt="Date and time"/><br/><sub><b>Date and time</b></sub></td></tr>
</table>

### 6.1 Starting a Search

On Home, tap **Where to?** and type your drop, or choose it on the map. Then check the rest:

| Field | What it does |
|-------|------------|
| **From and to** | Tap to change. The round button swaps them. |
| **Walk to pickup** | How far you would walk, from 100 m to 2 km. The circle on the map grows and shrinks with the slider. |
| **Date** | A calendar, up to 7 days ahead. |
| **Time** | A clock: turn the hand to the hour, then to the minutes. **Leave now** goes back to right away. |
| **Seats** | How many you need. |

Tap **Search rides**.

### 6.2 Using the Location Picker

1. Type a place in the search box and tap one of the suggestions, or
2. choose **Use where I am now**, or
3. choose **Choose on the map**, move the map until the pin is in the right spot, and tap **Set as pickup** or **Set as drop**.

Place names and addresses come from **Nominatim**. The map is drawn on your phone from **OpenFreeMap** road data, which is based on OpenStreetMap. If that can't be reached, the app uses OpenStreetMap's own map pictures.

### 6.3 How the Search Algorithm Works

When you tap **Search**, the Ridify backend performs the following process:

1. **Query Active Rides:** The server fetches all rides with status `available` or `accepted` that haven't expired (checked against `expiresAt`).

2. **Apply Filters:**
   - If you selected a specific vehicle type (e.g., "Sedan"), only rides with that vehicle type are returned.
   - If you selected a specific date, only rides departing on that date are returned.
   - With a chosen time, rides within 1 hour of it are returned, also just past midnight. With "Now", you see today's rides and anything leaving within 2 hours.

3. **Route Proximity Matching (The Core Algorithm):**
   For each remaining ride, the algorithm:
   - Takes the ride's **route polyline** (an array of GPS coordinates representing the driver's planned path).
   - Measures the distance from **your pickup point** to the whole route, including the road between its points. The closest place becomes your potential pickup index.
   - Does the same for **your destination point** to find your potential drop-off index.
   - If the route passes a place twice (a loop or a return trip), the shortest valid ride is used.
   - Checks if both distances are within the **search radius** (default: 2,000 meters, adjustable per deployment).
   - Critically checks that your **pickup index comes BEFORE your drop-off index** along the route — ensuring you're traveling in the same direction as the driver.

4. **Minimum Distance Check:** The calculated trip distance for your segment must be at least 1.5 km (configurable). This prevents trivially short ride matches.

5. **Route Preference Check:**
   - `flexible` — Your pickup and drop-off can be anywhere along the route.
   - `shared_start` — Your pickup must be within the search radius of the start of the route.
   - `nonstop` — Your pickup must be within the search radius of the start AND your drop-off within it of the end.

6. **Capacity Check (Sweep-Line):** The algorithm verifies that the vehicle has enough available seats on the segment you'd be traveling. This uses the sweep-line algorithm (explained in [Chapter 28](#chapter-28-the-sweep-line-matching-algorithm)).

7. **Fare Calculation:** Your individual fare is calculated as:
   ```
   Your Fare = Price per Seat × Your Seats × (Your Segment Distance / Total Route Distance)
   ```
   If your segment covers 99% or more of the route, you're charged the full fare to avoid rounding losses.

8. **Exclusion Filters:** The search automatically hides rides where:
   - You are the driver.
   - You have been declined or kicked from the ride.
   - You are already a passenger or have a pending request.

### 6.4 Understanding Search Results

The search returns a list of rides ranked by relevance. Each result includes computed data:
- `computedFare` — Your calculated fare for this specific segment.
- `computedDistance` — The distance you would travel.
- `startIndex` / `endIndex` — Your boarding and alighting points on the route.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 7: Browsing & Filtering Available Rides

<table>
<tr><td align="center" width="33%"><img src="assets/screenshots/available-rides.png" width="100%" alt="Available rides"/><br/><sub><b>Available rides</b></sub></td><td align="center" width="33%"><img src="assets/screenshots/sort-and-filter.png" width="100%" alt="Sort and filter"/><br/><sub><b>Sort and filter</b></sub></td><td align="center" width="33%"><img src="assets/screenshots/no-rides.png" width="100%" alt="No rides yet"/><br/><sub><b>No rides yet</b></sub></td></tr>
</table>

### 7.1 The Available Rides Screen

Each card shows:

| On the card | What it means |
|------------|-------------|
| **Time** | When the driver leaves. |
| **Fare** | What **you** pay for your part of the road, not the whole trip. |
| **Driver** | Their name, with a green tick if they are verified. |
| **Vehicle** | A picture and the name: Bike, Sedan or SUV. |
| **Kind of ride** | Nonstop, Shared start or Flexible. |
| **Seats and distance** | How many seats are left, and how far you would ride. |

### 7.2 Using Filters

Tap **Sort and filter** to sort by price and to show only some vehicles or kinds of ride.

### 7.3 Real-Time Updates on the Search Screen

The list is live. New rides slide in with a short outline, and rides that fill up or are cancelled slide out. You don't have to refresh, but you can pull down whenever you like.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 8: Joining a Ride & Cost-Splitting

<p align="center"><img src="assets/screenshots/your-rides.png" width="32%" alt="Your rides"/>&nbsp;&nbsp;<img src="assets/screenshots/before-start-rider.png" width="32%" alt="Booked"/><br/><sub><b>Your rides</b> · <b>Booked</b></sub></p>

### 8.1 Viewing Ride Details

Tap a ride to see where you get in and out, when it leaves, who drives, the seats that are left and what you would pay.

### 8.2 Requesting to Join

1. Check the details.
2. Ask to join.
3. The app sends your request to the server with:
   - Your email (from your authenticated session — never from client input).
   - Your name (fetched fresh from the database).
   - The number of seats you need.
   - Your pickup and drop-off coordinates and their corresponding route indices.
4. **Server-Side Fare Recalculation:** The server independently recalculates your fare based on the route geometry. This prevents any client-side fare manipulation — even if someone tampered with the app, they'd still be charged the correct amount.
5. **Optimistic Locking:** The request uses optimistic locking with automatic retry (up to 5 attempts with random jitter). If another user is simultaneously requesting the same ride, the system resolves the conflict gracefully.
6. Once submitted, your request appears in the driver's pending requests list.

### 8.3 After Requesting

- The ride appears under **Rides** → **Waiting for a reply**.
- You're automatically joined to the ride's Socket.IO room, so you'll receive real-time updates.
- The driver receives a `new_ride_request` event and can accept or decline.

### 8.4 Understanding the Cost-Splitting Formula

The cost-splitting in Ridify is **distance-proportional**, not a simple equal split:

```
Rider's Fare = Price per Seat × Seats Booked × (Rider's Segment Distance / Total Route Distance)
```

**Example:**
- A driver publishes a 100 km ride from City A to City D at ₹500 per seat.
- Rider 1 joins from City A to City B (first 30 km): Fare = ₹500 × (30/100) = **₹150**
- Rider 2 joins from City B to City D (last 70 km): Fare = ₹500 × (70/100) = **₹350**
- Both riders can be in the car simultaneously if their segments overlap, and seat availability is managed per-segment.

This system is fair because you only pay for the distance you actually travel.

**One seat at a time:** once a driver accepts you, your requests for other rides at the same time are withdrawn automatically, and you can't request or offer another ride that overlaps with it.

### 8.5 Cancelling Your Request

Open **Rides**, find it under **Waiting for a reply** and tap **Cancel**, then **Cancel request**. The driver no longer sees it.

Already accepted? Open the ride and use the **…** menu to cancel before it starts.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 9: The Live Ride Experience (Rider Perspective)

<table>
<tr><td align="center" width="33%"><img src="assets/screenshots/live-rider-on-the-way.png" width="100%" alt="On the way"/><br/><sub><b>On the way</b></sub></td><td align="center" width="33%"><img src="assets/screenshots/live-rider-board-now.png" width="100%" alt="Board now"/><br/><sub><b>Board now</b></sub></td><td align="center" width="33%"><img src="assets/screenshots/live-rider-on-board.png" width="100%" alt="On the road"/><br/><sub><b>On the road</b></sub></td></tr>
</table>

### 9.1 Before the Ride Starts

Once the driver accepts your request, opening the ride shows a **full-screen ride panel** with no map:
- Your pickup and drop, the departure time and how many co-riders there are.
- The driver's name and verification badge, and the **Chat** button.
- A note that **live location is off**. Nobody's GPS is read or shared at this stage, neither yours nor the driver's. The server also refuses to relay any location for a ride that hasn't started.

The driver's version lists the riders and where they get in, with the **Start ride** button.

### 9.2 Waiting for Pickup

When the driver taps **Start ride**, the map slides in. You see:
- the car, moving along the road, with the road behind it fading,
- yourself, your pickup and your drop,
- a panel with the driver, the vehicle and a **Chat** button.

You never see where the other riders are. Your own position goes **to the driver only, and only until you get in**.

### 9.3 Driver Arrived at Your Pickup

The panel changes to **Board now**, with the vehicle and the driver's name so you find the right car.

### 9.4 Boarding the Vehicle

1. Check the driver and the vehicle.
2. Get in and tap **I’m in the car**.

If your phone is in your bag, the driver can mark you as in too.

### 9.5 In Transit

The map follows the car to your drop. The panel shows where you get out, your fare and the weather there. **Chat** reaches the driver and the others in the car.

### 9.6 Arriving at Your Destination

When the driver drops you off, the last page opens with your fare and how far you rode.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 10: Trip Completion & Payment (Rider)

<p align="center"><img src="assets/screenshots/finished-rider.png" width="32%" alt="You’ve arrived"/><br/><sub><b>You’ve arrived</b></sub></p>

### 10.1 The Payment Model

Ridify currently operates on a **facilitated direct payment** model:
- The app **calculates** the exact fare each rider owes.
- The actual payment is made **directly between rider and driver** — cash, UPI, Venmo, Zelle, bank transfer, or any method both parties agree upon.
- The app does not process financial transactions.

### 10.2 Marking Payment as Complete

1. Pay the driver the amount on the screen.
2. Tap **I’ve paid ₹…**. The driver sees it straight away.
3. Not settled yet? Tap **Pay later**. The ride stays unpaid, and you can open it again from Home or Rides.

Only you can mark your fare as paid.

### 10.3 What If There's a Payment Dispute?

- If the rider leaves without paying, the system logs an `unpaidPassengers` entry when the ride ends.
- This is logged as a warning in the server logs: `Ride ${rideId} ended with N unpaid passenger(s)`.
- In future versions, a reputation system will track payment reliability.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>


<picture><source media="(prefers-color-scheme: light)" srcset="assets/manual/part-4-light.svg"/><img src="assets/manual/part-4.svg" width="100%" alt="Part IV"/></picture>

# Part IV: Driver's Handbook

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 11: Offering a Ride

<table>
<tr><td align="center" width="33%"><img src="assets/screenshots/offer-a-ride.png" width="100%" alt="Sedan"/><br/><sub><b>Sedan</b></sub></td><td align="center" width="33%"><img src="assets/screenshots/offer-suv.png" width="100%" alt="SUV"/><br/><sub><b>SUV</b></sub></td><td align="center" width="33%"><img src="assets/screenshots/offer-bike.png" width="100%" alt="Bike"/><br/><sub><b>Bike</b></sub></td></tr>
</table>

### 11.1 Prerequisites

To offer a ride, you need:
- A Ridify account (KYC verification is recommended but not strictly required in all deployments).
- A planned journey with a clear start and end point.

### 11.2 Creating a Ride Offer

1. On Home, tap **Offer a ride**. Everything is on one page.
2. **Pick your vehicle.** You can turn the picture with your finger.
3. **Fill in the rest:**

   | Setting | What it does | Limits |
   |---------|-------------|-------------|
   | **Where from and where to** | Your route. The road is worked out with **OSRM**. | Both needed. |
   | **Date and time** | A calendar and a clock. | From now up to 7 days ahead. |
   | **Kind of ride** | How flexible you are. See below. | |
   | **Empty seats** | How many you share. | Bike 1, sedan up to 4, SUV up to 6. |
   | **Price per seat** | Tap it and type the price for the whole way. Riders going only part of the way pay less. | ₹1 to ₹9,999. |

4. **The three kinds of ride:**

   | Preference | Description |
   |-----------|-------------|
   | **Flexible** | Riders can board and alight at any point along your route. This maximizes the number of potential matches. Ideal for long-distance trips. |
   | **Shared start** | Riders must board near the beginning of your route (within the first 10%). They can be dropped off anywhere. Good for daily commutes where everyone starts from the same area. |
   | **Nonstop** | Riders must board near the start AND be dropped off near the end. The most restrictive option — essentially only matches riders going the full distance with you. |

5. Tap **Offer ride**.

### 11.3 What Happens Next

- Your ride is saved to the MongoDB database with all details.
- The route polyline is stored as an array of `{lat, lng}` coordinates.
- If your route has more than 500 points (the server limit), it is automatically downsampled while preserving the start and end points.
- Your ride immediately appears in search results for riders looking for rides along your route.
- You are joined to the ride's Socket.IO room for real-time updates.
- The ride has an automatic expiry: it expires **15 minutes after the departure time** you set.

### 11.4 Route Distance and Fare Calculation

- The total route distance is checked on the server against the length of the route itself, so an impossible value is ignored.
- When a rider searches and finds your ride, their individual fare is computed as:
  ```
  Rider Fare = Your Price per Seat × Seats × (Rider's Segment Distance / Your Total Route Distance)
  ```
- This is recalculated on the server — even if a malicious client sends a tampered fare, the server recomputes it independently.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 12: Managing Join Requests

<p align="center"><img src="assets/screenshots/ride-detail.png" width="32%" alt="Ride detail"/>&nbsp;&nbsp;<img src="assets/screenshots/before-start-driver.png" width="32%" alt="Before the start"/><br/><sub><b>Ride detail</b> · <b>Before the start</b></sub></p>

### 12.1 Receiving Requests

When a rider requests to join your ride:
1. You receive a real-time `new_ride_request` Socket.IO event.
2. The **Rides** tab gets a badge, and the ride shows how many are new.
3. Open the ride to see each request with:
   - Rider's name and verification status (Not Verified / Pending / Verified).
   - Their pickup and drop-off locations.
   - Number of seats they need.
   - Their computed fare.

### 12.2 Accepting a Rider

1. Tap **"Accept"** on the rider's request.
2. The server performs a final **sweep-line capacity check** to ensure the seat(s) are still available for the rider's segment.
3. If capacity is confirmed:
   - The rider moves from `requests` to `passengers`.
   - If this is the first accepted rider, the ride status changes from `available` to `accepted`.
   - All participants are notified via the `ride_accepted` Socket.IO event.
   - The rider is automatically joined to the ride's Socket.IO room.
4. **Auto-Decline on Full:** If accepting this rider causes other pending requests to no longer fit (capacity exceeded on overlapping segments), those conflicting requests are automatically declined and the affected riders are notified.
5. **Full Status:** If the vehicle is now completely full on every segment of the route, the ride status changes to `full` and it no longer appears in search results.

### 12.3 Declining a Rider

1. Tap **"Decline"** on the rider's request.
2. The rider is moved from `requests` to `declined`.
3. The declined rider receives a `ride_cancelled` event and is removed from the ride's Socket.IO room.
4. A declined rider **cannot re-request** the same ride — they will need to find another one.
5. If all requests and passengers are removed, the ride returns to `available` status.

### 12.4 Removing a Passenger

If you need to remove an already-accepted passenger (before or during the ride):
1. Open the ride, tap **Riders** and find the passenger.
2. Tap **Remove** and confirm.
3. The passenger is removed from `passengers`, `boardedPassengers`, and `arrivedAt` lists.
4. Their `kickedAt` timestamp is recorded.
5. They receive a `passenger_kicked` event and are removed from the ride room.
6. Kicked passengers **cannot re-request** the same ride.
7. If the ride was `full`, removing a passenger changes the status back to `accepted`, and the ride reappears in search results.

### 12.5 Concurrency & Optimistic Locking

All request acceptance and rider management operations use **optimistic locking** to prevent race conditions:
- Every ride document has an `optimisticLock` version counter.
- When the server processes an accept/decline/kick, it includes the current lock version in the database update query.
- If another update happened in between (e.g., two admins acting simultaneously), the update fails and the system retries automatically (up to 5 times with random 20–100ms jitter).
- If all retries fail, you'll see a "This ride just changed. Please try again." message.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 13: Starting & Managing the Trip

<table>
<tr><td align="center" width="33%"><img src="assets/screenshots/live-driver-next-stop.png" width="100%" alt="Next stop"/><br/><sub><b>Next stop</b></sub></td><td align="center" width="33%"><img src="assets/screenshots/live-driver-arrived.png" width="100%" alt="At the pickup"/><br/><sub><b>At the pickup</b></sub></td><td align="center" width="33%"><img src="assets/screenshots/live-driver-drop-off.png" width="100%" alt="At the drop"/><br/><sub><b>At the drop</b></sub></td></tr>
</table>

### 13.1 Starting the Ride

When you're ready to begin your journey:
1. Open the ride from **Home** or **Rides**.
2. Tap **"Start Ride"**. You need at least one accepted passenger, no other ride in progress, and it must be at most 2 hours before departure.
3. **What happens on the server:**
   - The ride status changes to `started`.
   - A `startedAt` timestamp is recorded.
   - All pending requests are **automatically declined** — the ride is no longer accepting new passengers.
   - Declined requesters receive a `ride_cancelled` event.
   - For `nonstop` and `shared_start` rides, all accepted passengers are immediately marked as "arrived at" (ready for boarding).
   - All participants receive a `ride_started` event.
   - The ride disappears from search results.
4. **Live location sharing begins.** Your GPS position is sent to your passengers every ~1.5 seconds via Socket.IO, and continues while you use a navigation app or the screen is off.

### 13.2 The Live Tracking Screen (Driver View)

- **At the top:** the next stop, who gets in or out there, and a button that opens the directions in your maps app.
- **On the map:** your car, the road ahead, and everyone's pickup and drop. Riders who are still waiting share where they are.
- **In the panel:** where you're going, how many seats are taken and every stop in order.
- **One big button** that always says what to do next, with **Chat** and **Riders** under it.

Drag the panel up to see the whole trip.

### 13.3 Managing Passengers During the Trip

| The button says | Tap it when | What happens |
|---|---|---|
| **I’ve arrived** | you're at the pickup | The rider's screen changes to **Board now**. On nonstop and shared start rides everyone is told at once. |
| **… is in** | the rider got in | The seat counts as taken. The rider can also tap **I’m in the car**. |
| **Drop off …** | you're at their drop | You see what to collect. |
| **I’ve got ₹…** | you have the money | The rider is out and the seat is free again. |
| **Finish ride** | everyone is out | You see all the fares and confirm. |

You can drop someone off earlier with the small button next to their stop. The server checks that the car is never too full.

### 13.4 Route Preference Behavior During the Trip

| Action | Flexible | Shared Start | Nonstop |
|--------|----------|-------------|---------|
| **Arrive** | Per-passenger | All passengers at once | All passengers at once |
| **Board** | Per-passenger | Per-passenger | Per-passenger |
| **Drop Off** | Per-passenger | Per-passenger | Per-passenger (or auto at end) |
| **End Ride** | Drop everyone off first | Auto-drops everyone on board | Auto-drops everyone on board |

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 14: Trip Completion & Earnings (Driver)

<table>
<tr><td align="center" width="33%"><img src="assets/screenshots/collect.png" width="100%" alt="Collect"/><br/><sub><b>Collect</b></sub></td><td align="center" width="33%"><img src="assets/screenshots/end-ride.png" width="100%" alt="End ride"/><br/><sub><b>End ride</b></sub></td><td align="center" width="33%"><img src="assets/screenshots/finished-driver.png" width="100%" alt="Nice drive"/><br/><sub><b>Nice drive</b></sub></td></tr>
</table>

### 14.1 Ending the Trip

1. Tap **Finish ride**, or **End** when nobody is left to pick up.
2. Check the fares and the total, then tap **Confirm and finish**.
   - **Nonstop and shared start:** everyone still in the car gets out here.
   - **Flexible:** drop everyone off first.
   - Someone never showed up? Remove them under **Riders**. They pay nothing.
3. Everyone's phone shows that the ride is over, and it moves to **History**.

### 14.2 The Driver Completion Screen

**Nice drive** shows what you earned, what each rider paid, and your driving so far.

### 14.3 Understanding Earnings

Your total earnings for a ride = Sum of all passengers' individual fares.

Since fares are distance-proportional, at ₹500 per seat for a 100 km ride, with one seat each:
- Rider A traveled 30 km → Paid ₹150
- Rider B traveled 70 km → Paid ₹350
- **Your total earnings: ₹500**

Note: In the current version, Ridify does not take a commission. The full fare goes to the driver.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 15: Driver Statistics Dashboard

### 15.1 Accessing Your Stats

You see them under **Your driving so far** when you finish a ride. **Earned** and **Spent** are on Home, with every ride behind them in **History**.

### 15.2 Available Metrics

| Metric | Description |
|--------|-------------|
| **Total Rides** | Number of completed rides where you were the driver. |
| **Total Distance (km)** | Sum of `totalDistance` across all your completed rides. |
| **Total Online Time (minutes)** | Sum of duration (`completedAt - startedAt`) for all completed rides. |

These stats are calculated via a MongoDB aggregation pipeline on the server and are always up-to-date.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>


<picture><source media="(prefers-color-scheme: light)" srcset="assets/manual/part-5-light.svg"/><img src="assets/manual/part-5.svg" width="100%" alt="Part V"/></picture>

# Part V: Communication & Social

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 16: In-App Chat System

<p align="center"><img src="assets/screenshots/chat.png" width="32%" alt="Chat"/><br/><sub><b>Chat</b></sub></p>

### 16.1 Overview

Every ride has a dedicated **group chat room**. This allows the driver and all accepted co-passengers to communicate without exchanging personal phone numbers or social media accounts.

### 16.2 Who Can Chat?

| Role | Can Send Messages? |
|------|-------------------|
| Driver | ✅ Yes |
| Accepted Passenger | ✅ Yes |
| Boarded Passenger | ✅ Yes |
| Pending Requester | ❌ No |
| Declined/Kicked User | ❌ No |
| Dropped-Off Passenger | ❌ No (ride must still be active) |

### 16.3 Sending a Message

1. Open the ride.
2. Tap **Chat**.
3. Type your message (max 1,000 characters, configurable via `CHAT_MAX_LENGTH`).
4. Tap **Send**.

### 16.4 Message Features

| Feature | Description |
|---------|-------------|
| **Reply** | Swipe a message to answer it. The reply includes the original sender's name and text. |
| **Your location** | Send where you are with one tap. The others can open it in their maps app. |
| **Try again** | A message that didn't go out says so. Tap it to send it again. |
| **Real-time delivery** | Messages are delivered instantly via Socket.IO to all participants — both through the ride room and direct per-user emission for reliability. |
| **HTML sanitization** | HTML tags are removed server-side, and the apps only ever show messages as plain text. |
| **Sender name** | The sender's name is always fetched fresh from the database — not from client input — preventing impersonation. |
| **Chat history** | Messages are stored in the ride document's `chatMessages` array (the latest 500 per ride). The full chat history is available when you open the chat screen. |
| **Offline resilience** | Messages are emitted to participants' personal socket rooms in addition to the ride room. This ensures delivery even if the user's ride room membership was lost due to a mobile data NAT timeout. |

### 16.5 Chat Limitations

- Chat is **disabled** once a ride is `completed` or `cancelled`.
- The latest 500 messages per ride are kept; older ones roll off.
- Each message has a maximum length of 1,000 characters (server-enforced).
- No pictures or files.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 17: Your Rides & Ride History

<p align="center"><img src="assets/screenshots/your-rides.png" width="32%" alt="Your rides"/>&nbsp;&nbsp;<img src="assets/screenshots/history.png" width="32%" alt="History"/><br/><sub><b>Your rides</b> · <b>History</b></sub></p>

### 17.1 Your Rides

| Section | What's there |
|----------|-------------|
| **Happening now** | A ride that is on the road. |
| **Posted by you** | Rides you offer, with the seats taken and how many people are waiting for an answer. |
| **Booked** | Rides you're accepted on, and who drives. |
| **Waiting for a reply** | Rides you asked to join. You can still cancel. |

### 17.2 History

Finished and cancelled rides, with the route, date, distance, how long it took, and what you earned or paid. The server deletes them 30 days after the last change.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 18: Who Travelled

<p align="center"><img src="assets/screenshots/who-travelled.png" width="32%" alt="Who travelled"/><br/><sub><b>Who travelled</b></sub></p>

In **History**, tap the riders of a trip you drove to see who came along, where they got in and out, how far they rode and what they paid.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>


<picture><source media="(prefers-color-scheme: light)" srcset="assets/manual/part-6-light.svg"/><img src="assets/manual/part-6.svg" width="100%" alt="Part VI"/></picture>

# Part VI: Administration

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 19: Admin Panel Overview

<p align="center"><img src="assets/screenshots/admin-overview.png" width="32%" alt="Overview"/><br/><sub><b>Overview</b></sub></p>

### 19.1 What Is the Admin Panel?

The Admin Panel is a secure, dedicated interface within the Ridify app that is accessible only to users whose email addresses are listed in the `ADMIN_EMAILS` environment variable on the server. Admins are regular users with elevated privileges.

### 19.2 Accessing the Admin Panel

1. Log in with an email that is configured as an admin email.
2. The app automatically detects your admin status from the login response (`isAdmin: true`).
3. Open **Account** → **Admin panel**.

### 19.3 Admin Panel Sections

| Section | Purpose |
|---------|---------|
| **Overview** | Numbers, the newest users, who may sign up, and the danger zone. |
| **Users** | Search, create, edit and delete accounts. |
| **Rides** | View all rides (active, completed, cancelled), force-cancel, or delete. |
| **Verify** | Look at the IDs people sent, and approve or reject them. |

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 20: User Management & Moderation

<p align="center"><img src="assets/screenshots/admin-users.png" width="32%" alt="Users"/>&nbsp;&nbsp;<img src="assets/screenshots/admin-user.png" width="32%" alt="One user"/><br/><sub><b>Users</b> · <b>One user</b></sub></p>

### 20.1 Viewing Users

The list shows everyone's name, email, tick and the day they joined. Search by name or email. **Create user** adds an account that can log in right away, without an email code.

### 20.2 Viewing User Details

Tap a user to see their age, when they joined, their ID, whether they are verified and the ID photo they sent, if any. **Revoke tick** takes a verification away again.

### 20.3 Editing a User

Admins can update a user's:
- **Name** (max 500 characters).
- **Age** (max 3 digits).
- **Email cannot be changed** — this is enforced server-side due to cascade complexities (email is used as the unique identifier in rides, chat messages, and socket rooms).

When you update a user's name, the change is **automatically cascaded** across:
- All rides where they are the driver (updates `riderName`).
- All rides where they are a passenger/requester (updates `riderDetails[email].riderName`).
- All chat messages they've sent (updates `sender` field).

### 20.4 Banning a User

The app has no ban button. Send `POST /api/admin/users/:id/ban` as an admin.

1. The server looks up the user.
2. Their `isBanned` field is set to `true`.
3. **Effect:**
   - The user cannot log in — they receive an "Account suspended" error.
   - Their existing JWT tokens will fail during refresh (the refresh endpoint checks `isBanned`).
   - They are effectively locked out of the platform.

### 20.5 Unbanning a User

Send `POST /api/admin/users/:id/unban` as an admin.

1. The server looks up the user.
2. Their `isBanned` field is set to `false`.
3. They can log in normally again.

### 20.6 Deleting a User

1. Tap **Delete user** and confirm.
2. **Cascade effects:**
   - All active rides where they are the driver are **cancelled**.
   - All co-passengers and requesters on those rides are notified via Socket.IO.
   - Their seats and pending requests on other rides are freed, and those drivers are notified.
   - They are signed out on every device.
   - Their user record is permanently deleted.

### 20.7 Bulk Delete

Hold a name to choose several people, then delete them together (at most 100 at a time). The admin's own account is protected and cannot be included in a bulk delete.

### 20.8 Delete All Users

In the **Danger zone** on the Overview. It deletes every user **except the admin** who triggered the action, and all rides. A `database_wiped` event is broadcast to all connected clients.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 21: Ride Monitoring & Force Controls

<p align="center"><img src="assets/screenshots/admin-rides.png" width="32%" alt="Rides"/><br/><sub><b>Rides</b></sub></p>

### 21.1 Viewing All Rides

The Rides section shows all rides with filtering options:

| Filter | Options |
|--------|---------|
| **Status** | Available, Accepted, Full, Started, Completed, Cancelled |
| **Driver Email** | Filter by a specific driver's email. |

Rides are displayed with route information (excluding the full route path for performance) and paginated (max 50 per page).

### 21.2 Force-Cancelling a Ride

If a ride needs to be stopped for safety or policy reasons:
1. Open the ride, tap **Cancel ride** and confirm.
2. All pending requests are automatically declined.
3. The ride status changes to `cancelled`.
4. All participants are notified via Socket.IO with `adminCancelled: true`.

### 21.3 Deleting a Ride

Completely removes a ride record from the database. All connected clients receive a `ride_cancelled` event with `adminDeleted: true`.

### 21.4 Wiping All Rides

Permanently deletes every ride in the database. An `all_rides_wiped` event is broadcast to all connected clients.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 22: KYC Document Verification Workflow

<p align="center"><img src="assets/screenshots/admin-verify.png" width="32%" alt="Verify"/><br/><sub><b>Verify</b></sub></p>

### 22.1 The Verification Queue

Open **Verify** to see everyone with `verificationStatus: 'pending'`.

### 22.2 Reviewing a Document

For each pending verification:
1. The admin can see the user's name, email, and the photo of their ID (stored on Google Drive).
2. Tap the photo to see it full size.
3. **Verification checklist:**
   - Is the document a valid government-issued ID?
   - Is the name on the document consistent with the user's registered name?
   - Is the document legible and not expired?
   - Are all four corners visible?

### 22.3 Approving a Verification

1. Tap **"Approve"**.
2. The user's `documentsVerified` is set to `true` and `verificationStatus` to `'verified'`.
3. **Cascade:** The verification status is propagated to ALL rides where this user is a driver or passenger. The `driverVerificationStatus` field and `riderDetails[email].verificationStatus` fields are updated across all rides.
4. The user will see a ✅ verified badge next to their name.

### 22.4 Rejecting a Verification

1. Tap **"Reject"**.
2. The user's `verificationStatus` is reset to `'none'` and their `idUrl` is cleared.
3. **Cascade:** Same as approval — the status is propagated across all rides.
4. The user will need to upload a new, valid document.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 23: Platform Statistics Dashboard

### 23.1 Dashboard Metrics

The admin dashboard provides these real-time metrics:

| Metric | Description |
|--------|-------------|
| **Total Users** | All registered accounts. |
| **Total Rides** | All rides ever created. |
| **Available Rides** | Rides currently open for requests. |
| **Accepted Rides** | Rides with at least one accepted passenger. |
| **Full Rides** | Rides where every segment is at capacity. |
| **Started Rides** | Rides currently in progress. |
| **Completed Rides** | Successfully finished rides. |
| **Cancelled Rides** | Rides that were cancelled. |
| **Active Rides** | Sum of Available + Accepted + Started + Full. |
| **Recent Users** | The 5 most recently registered users. |

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>


<picture><source media="(prefers-color-scheme: light)" srcset="assets/manual/part-7-light.svg"/><img src="assets/manual/part-7.svg" width="100%" alt="Part VII"/></picture>

# Part VII: Technical Deep Dive

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 24: System Architecture Overview

<p align="center"><picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/architecture-light.svg"/><img src="assets/readme/architecture.svg" width="100%" alt="Ridify system architecture"/></picture></p>

Ridify follows a **client-server architecture** with four distinct layers:

### 24.1 Client Layer (Flutter)

| Component | Technology | Purpose |
|-----------|-----------|---------|
| UI Framework | Flutter 3.x + Dart | Cross-platform mobile user interface. |
| State | Plain Flutter state and listeners | Each screen keeps its own state and listens for live events. |
| Maps | `flutter_map` + own drawing in `lib/ui/road_map.dart` | Draws OpenFreeMap road data on the phone, with OpenStreetMap pictures as a backup. |
| Films | `video_player` | The mountain drive and the turning vehicles, at 60 frames a second. |
| Location | `geolocator` | Device GPS and permission management. |
| WebSocket Client | `socket_io_client` | Real-time bidirectional communication. |
| HTTP Client | `http` | REST API calls. |
| Token Storage | `flutter_secure_storage` | Encrypted, secure JWT token storage on device. |
| Geocoding | `place_search_service`, `location_service` | Convert addresses to coordinates and vice-versa. |

### 24.2 Backend Layer (Node.js + Express)

| Component | Technology | Purpose |
|-----------|-----------|---------|
| Runtime | Node.js 20+ | JavaScript runtime. |
| HTTP Framework | Express 5.x | RESTful API routing and middleware. |
| WebSocket Server | Socket.IO 4.8 | Real-time event broadcasting. |
| Geospatial Math | `utils/routeMatcher.js` | Distance measurements, route matching and fares, without a library. |
| Authentication | `jsonwebtoken` + `bcrypt` | JWT token signing/verification + password hashing. |
| Logging | `winston` | Structured, leveled logging (info, warn, error). |
| Security | `helmet` | HTTP security headers (CSP, HSTS, X-Frame-Options, etc.). |
| Rate Limiting | `express-rate-limit` | Per-IP and per-email request throttling. |

### 24.3 Database Layer (MongoDB)

| Collection | Purpose |
|-----------|---------|
| `users` | User accounts, credentials, verification status, ban status. |
| `rides` | Ride data including route, passengers, chat messages, lifecycle state. |
| `otpverifications` | Temporary OTP records for sign-up (auto-deleted after 10 minutes via TTL index). |

### 24.4 External Services

| Service | Integration Method | Purpose |
|---------|--------------------|---------|
| OSRM | HTTP (public API or self-hosted) | Calculates optimal driving routes between two points. Returns a polyline of GPS coordinates. |
| OpenFreeMap | HTTP | The road data the app draws its map from. |
| Nominatim | HTTP (OpenStreetMap) | Forward and reverse geocoding — converting between addresses and GPS coordinates. |
| EmailJS | HTTP API | Sends OTP emails for sign-up and login. |
| Google Apps Script | HTTP POST webhook | Uploads KYC identity documents to Google Drive. |

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 25: Authentication & Token System

<p align="center"><picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/authflow-light.svg"/><img src="assets/readme/authflow.svg" width="100%" alt="Authentication and token flow"/></picture></p>

### 25.1 Token Architecture

Ridify uses a **two-token system**:

| Token | Purpose | Lifespan | Storage |
|-------|---------|---------|---------|
| **Access Token** | Authorizes API requests. Sent in the `Authorization: Bearer <token>` header. | 15 minutes | In-memory + `flutter_secure_storage` |
| **Refresh Token** | Used to obtain new access tokens without re-logging in. | 7 days | `flutter_secure_storage` on device; stored as an array in the `user.refreshTokens` field in the database. |

### 25.2 Token Flow

```
1. User logs in → Server returns accessToken + refreshToken
2. Client stores both tokens securely
3. Client sends accessToken with every API request
4. When accessToken expires (15 min):
   a. Client sends refreshToken to POST /api/auth/refresh
   b. Server validates refreshToken exists in user.refreshTokens[]
   c. Server checks user is not banned
   d. Server returns new accessToken
5. When refreshToken expires (7 days):
   a. User must log in again with password or OTP
```

### 25.3 Token Revocation

- **On logout:** The specific refresh token is removed from `user.refreshTokens[]`.
- **On password change:** ALL refresh tokens are cleared, logging the user out everywhere.
- **On ban:** The refresh endpoint rejects the token with a `ACCOUNT_BANNED` error code.
- **On account deletion:** The entire user record is deleted, invalidating all tokens.

### 25.4 Socket.IO Authentication

WebSocket connections are also authenticated:
1. When connecting, the client sends the JWT access token in `socket.handshake.auth.token`.
2. The Socket.IO middleware (`io.use()`) verifies the token.
3. If valid, the user's email and ID are attached to the socket object.
4. If invalid, the connection is rejected with an error.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 26: Database Schema Reference

### 26.1 User Schema

```javascript
{
  name:               String (required, max 500 chars),
  age:                String (max 3 chars),
  email:              String (unique, required, lowercase, max 500 chars),
  password:           String (bcrypt hashed, select: false),
  isVerified:         Boolean (default: false),
  otp:                String (SHA-256 hashed, select: false),
  otpExpiry:          Date (select: false),
  otpAttempts:        Number (default: 0, select: false),
  lastOtpSentAt:      Date (select: false),
  refreshTokens:      [String] (select: false),
  isBanned:           Boolean (default: false),
  documentsVerified:  Boolean (default: false),
  verificationStatus: String (enum: ['none', 'pending', 'verified']),
  idUrl:              String (Google Drive URL),
  timestamps:         { createdAt, updatedAt }
}
```

**Indexes:** `createdAt: 1`

### 26.2 Ride Schema

```javascript
{
  riderName:              String (driver's name),
  riderEmail:             String (driver's email, required),
  driverVerificationStatus: String (enum: ['none', 'pending', 'verified']),
  pickupLocation:         String (human-readable address),
  pickupLat/pickupLng:    Number (GPS coordinates),
  destination:            String (human-readable address),
  destLat/destLng:        Number (GPS coordinates),
  pickupCoords:           GeoJSON Point (for 2dsphere queries),
  departureTime:          String (formatted date/time string),
  expiresAt:              Number (epoch ms — auto-expiry timestamp),
  optimisticLock:         Number (for concurrency control),
  fare:                   Number (total fare, min 1),
  status:                 String (enum: ['available', 'accepted', 'full',
                                         'started', 'completed', 'cancelled']),
  vehicleType:            String (enum: ['Bike', 'Sedan', 'SUV']),
  totalSeats:             Number (1-8),
  availableSeats:         Number,
  routePath:              [{lat: Number, lng: Number}] (GPS polyline, max 500 points),
  totalDistance:           Number (km),
  routePreference:        String (enum: ['flexible', 'shared_start', 'nonstop']),
  
  // Passenger tracking
  riderDetails:           Map<email → {
    pickupLat, pickupLng, destLat, destLng,
    pickupLocation, destination, fare, distance,
    seats, startIndex, endIndex, paid, riderName,
    verificationStatus, boardedAt, droppedAt, kickedAt
  }>,
  requests:               [String] (emails of pending requesters),
  passengers:             [String] (emails of accepted passengers),
  boardedPassengers:      [String] (emails of physically boarded),
  droppedPassengers:      [String] (emails of dropped-off),
  paidPassengers:         [String] (emails who marked payment),
  arrivedAt:              [String] (emails where driver has arrived),
  declined:               [String] (emails declined by driver),
  kicked:                 [String] (emails kicked by driver),
  cancelledRequests:      [String] (emails who self-cancelled their request),
  seatAllocations:        Map<email → Number>,
  
  // Chat
  chatMessages:           [{
    sender: String, senderEmail: String,
    text: String (max 1000 chars),
    timestamp: String (ISO),
    replyTo: { sender: String, text: String }
  }] (max 500 messages),
  
  startedAt:              Date,
  completedAt:            Date,
  timestamps:             { createdAt, updatedAt }
}
```

**Indexes:**
- `pickupCoords: "2dsphere"` — Geospatial queries.
- `riderEmail + status` — Find driver's active rides.
- `passengers` — Find rides where user is a passenger.
- `requests` — Find rides where user has pending request.
- `droppedPassengers` — Historical queries.
- `status + expiresAt` — Efficient expired ride queries.
- `status + vehicleType + departureTime` — Compound search filter.
- `updatedAt` (TTL) — **Auto-deletes** completed/cancelled rides after 30 days.

### 26.3 OTP Verification Schema

```javascript
{
  email:          String (required, lowercase),
  otp:            String (plaintext — used only for signup verification),
  createdAt:      Date (default: now, TTL: 10 minutes — auto-deleted),
  lastOtpSentAt:  Date
}
```

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 27: The Ride Lifecycle State Machine

<p align="center"><picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/lifecycle-light.svg"/><img src="assets/readme/lifecycle.svg" width="100%" alt="Animated ride lifecycle"/></picture></p>

```
                    ┌─────────────┐
                    │  available   │ ← Ride is published, open for requests
                    └──────┬──────┘
                           │ First rider accepted
                           ▼
                    ┌─────────────┐
                    │  accepted    │ ← Has passengers, still accepting more
                    └──────┬──────┘
                           │ All segments full
                           ▼
                    ┌─────────────┐
                    │    full      │ ← No more capacity on any segment
                    └──────┬──────┘
                           │
              ┌────────────┤ Driver taps "Start Ride"
              │            ▼
              │     ┌─────────────┐
              │     │   started    │ ← Driver is en route, live tracking active
              │     └──────┬──────┘
              │            │ Driver taps "Finish"  
              │            ▼
              │     ┌─────────────┐
              │     │  completed   │ ← Trip finished, payments pending
              │     └─────────────┘
              │
              │  Driver/Admin/System cancels at any point
              │            │
              └────────────▼
                    ┌─────────────┐
                    │  cancelled   │ ← Ride is cancelled
                    └─────────────┘
```

**Transition Rules:**
- `available` → `accepted`: When the first rider is accepted.
- `accepted` → `full`: When the sweep-line determines every segment is at capacity.
- `full` → `accepted`: When a passenger is kicked, freeing capacity.
- `accepted` → `available`: When all passengers and requests are removed.
- `available`/`accepted`/`full` → `started`: When the driver starts the ride. Pending requests are auto-declined.
- `started` → `completed`: When the driver ends the ride.
- Any active state → `cancelled`: By driver, admin, or auto-cleanup (rides that were never started or never ended, see [32.4](#324-stale-ride-auto-cleanup)).
- `completed`/`cancelled` → *(auto-deleted)*: After 30 days via MongoDB TTL index.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 28: The Sweep-Line Matching Algorithm

<p align="center"><picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/sweepline-light.svg"/><img src="assets/readme/sweepline.svg" width="100%" alt="Animated sweep-line capacity check"/></picture></p>

### 28.1 The Problem

Traditional ride-sharing apps use simple seat counting: "3 seats available, 2 passengers = 1 seat left." But this doesn't account for **segment overlap**. Consider:

- A car has 2 seats.
- Rider A travels from Point 10 to Point 50 on the route (1 seat).
- Rider B travels from Point 60 to Point 90 (1 seat).
- Since their segments don't overlap, both can travel in the car — even though "2 passengers = 0 seats" would suggest the car is full for a third rider.
- Rider C wants to travel from Point 20 to Point 40 (1 seat). Under simple counting, they'd be rejected. But with sweep-line, we see that at Point 20, only Rider A is in the car (1/2 seats used), so Rider C can fit!

### 28.2 How Ridify Solves It

The sweep-line algorithm works as follows:

1. **Create events:** For each existing passenger, create two events:
   - A **pickup event** at their `startIndex` with change = `+seats`.
   - A **dropoff event** at their `endIndex` with change = `-seats`.

2. **Add the new request:** Add the candidate rider's pickup (+seats) and dropoff (-seats) events.

3. **Sort events:** By index first, then by change value (dropoffs before pickups at the same index — so a seat is freed before a new passenger tries to use it).

4. **Sweep:** Walk through the sorted events, maintaining a running count of currently occupied seats. Track the **peak** occupancy.

5. **Decision:** If the peak occupancy ≤ `totalSeats`, the new rider fits. Otherwise, they don't.

### 28.3 Capacity Check Variants

| Function | Used When | Counts |
|----------|----------|--------|
| `checkCapacityForSearch` | Searching for rides | Only accepted passengers (pending requests don't count). Ensures rides stay visible until genuinely full. |
| `checkCapacityForRequest` | Requesting to join | Only accepted passengers (allows multiple simultaneous requests to the same ride). |
| `checkCapacity` | Accepting a rider | Only accepted passengers (the just-accepted rider is already in the passengers list). |

### 28.4 Example

```
Route: [0] ───────── [25] ───────── [50] ───────── [75] ───────── [100]
Car capacity: 2 seats

Rider A: [10 ─────────── 60]  (1 seat)
Rider B: [40 ─────────────────── 90]  (1 seat)

Events (sorted):
  Index 10: +1 (A boards)
  Index 40: +1 (B boards)
  Index 60: -1 (A alights)
  Index 90: -1 (B alights)

Sweep:
  At 10: occupancy = 1  ← OK (≤ 2)
  At 40: occupancy = 2  ← OK (≤ 2) — peak!
  At 60: occupancy = 1
  At 90: occupancy = 0

Peak = 2 = totalSeats → Car is at capacity between [40, 60].

New Rider C: [65 ─── 85] (1 seat)?
  Add events: Index 65: +1, Index 85: -1
  New sweep peak would be max(2, 1+1) = 2 ← Still OK! Rider C can board.

New Rider D: [30 ─── 55] (1 seat)?
  Add events: Index 30: +1, Index 55: -1
  At Index 40: 1(A) + 1(D) + 1(B) = 3 > 2 ← Exceeds capacity! Rider D rejected.
```

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 29: Real-Time Communication (Socket.IO)

### 29.1 Connection Architecture

Every authenticated user maintains a persistent WebSocket connection to the Ridify server.

**Room Structure:**
- Each user joins a **personal room** named after their email address. This enables sending events to a specific user across all their connected devices.
- Each user automatically joins **ride rooms** for all their active rides (found via database query on connection).
- The **global search room** (`global_search_room`) is joined by users who are actively browsing search results.

### 29.2 Event Reference

| Event Name | Direction | Description |
|------------|-----------|-------------|
| `new_ride_request` | Server → Client | A rider has requested to join a ride. |
| `ride_accepted` | Server → Client | A rider's request has been accepted. |
| `ride_cancelled` | Server → Client | A ride has been cancelled or a request declined. |
| `ride_updated` | Server → Client | Generic ride state update (capacity change, etc.). |
| `ride_started` | Server → Client | The driver has started the ride. |
| `driver_arrived` | Server → Client | The driver has arrived at a passenger's pickup. |
| `passenger_boarded` | Server → Client | A passenger has boarded the vehicle. |
| `passenger_dropped` | Server → Client | A passenger has been dropped off. |
| `passenger_paid` | Server → Client | A passenger has marked their payment as complete. |
| `passenger_kicked` | Server → Client | A passenger has been kicked from the ride. |
| `ride_ended` | Server → Client | The trip is complete. |
| `receive_message` | Server → Client | A new chat message has been sent. |
| `driver_location_update` | Client → Server → Clients | Driver broadcasts GPS position (throttled to 1 update per 1.5s). |
| `request_driver_location` | Client → Server → Driver | A passenger requests the driver's current location. |
| `join_ride` | Client → Server | Explicitly join a ride's room. |
| `leave_ride` | Client → Server | Leave a ride's room. |
| `join_global_search_room` | Client → Server | Join the search results room. |
| `leave_global_search_room` | Client → Server | Leave the search results room. |
| `database_wiped` | Server → All | Admin wiped the database. |

### 29.3 Reliability

To handle mobile network instability (NAT timeouts, data drops), every event is emitted through **two channels**:
1. The **ride room** (standard Socket.IO room broadcast).
2. **Direct per-user emission** via the user's personal room.

This dual-channel approach ensures events are delivered even if a user's ride room membership was silently lost during a reconnect.

### 29.4 Configuration

| Parameter | Default | Description |
|-----------|---------|-------------|
| `SOCKET_PING_INTERVAL` | 25,000ms (25s) | How often the server pings the client. Set higher than default for mobile data tolerance. |
| `SOCKET_PING_TIMEOUT` | 20,000ms (20s) | How long to wait for a pong before considering the connection dead. Generous for mobile. |
| Location update cooldown | 1,500ms | Minimum interval between location broadcasts from the same driver. |

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 30: REST API Reference

### 30.1 Base URL

```
http://<server-ip>:<port>/api
```

### 30.2 Authentication Routes — `/api/auth`

| Method | Endpoint | Auth? | Description |
|--------|----------|-------|-------------|
| `POST` | `/signup-otp-request` | No | Request OTP for new account registration. |
| `POST` | `/register` | No | Register a new account with name, email, password, and OTP. |
| `POST` | `/login` | No | Log in with email + password or email + OTP. |
| `POST` | `/login-otp-request` | No | Request OTP for passwordless login. |
| `POST` | `/refresh` | No | Exchange a refresh token for a new access token. |
| `POST` | `/logout` | Yes | Revoke the provided refresh token. |
| `PATCH` | `/change-password` | Yes | Change password (requires current password). |
| `PATCH` | `/user/:email` | Yes | Update own profile (name, age). |
| `POST` | `/user/:email/upload-id` | Yes | Upload KYC identity document. |
| `GET` | `/user/:email/profile` | Yes | Fetch own profile details. |
| `DELETE` | `/user/:email` | Yes | Delete own account (or admin can delete any). |
| `DELETE` | `/users` | Yes (Admin) | Delete all users except the requesting admin. |

### 30.3 Ride Routes — `/api/rides`

| Method | Endpoint | Auth? | Description |
|--------|----------|-------|-------------|
| `GET` | `/search` | Yes | Search for available rides by coordinates, date, vehicle type. |
| `GET` | `/stats/driver` | Yes | Get the authenticated driver's statistics. |
| `GET` | `/` | Yes | Get all rides the user is involved in (paginated). |
| `GET` | `/:id` | Yes | Get a specific ride by ID (full details including chat). |
| `POST` | `/` | Yes | Create a new ride. |
| `PATCH` | `/cancel/:id` | Yes | Cancel a ride (driver or admin only). |
| `PATCH` | `/request/:id` | Yes | Request to join a ride. |
| `PATCH` | `/accept/:id/:passengerEmail` | Yes | Accept a rider's request (driver only). |
| `PATCH` | `/decline/:id/:passengerEmail` | Yes | Decline a rider's request (driver or self). |
| `PATCH` | `/kick/:id/:passengerEmail` | Yes | Kick a passenger (driver only). |
| `PATCH` | `/arrive/:id/:passengerEmail` | Yes | Mark driver arrived at passenger's pickup. |
| `PATCH` | `/board/:id/:passengerEmail` | Yes | Mark passenger as boarded. |
| `PATCH` | `/dropoff/:id/:passengerEmail` | Yes | Drop off a boarded passenger. |
| `PATCH` | `/pay/:id/:passengerEmail` | Yes | Mark self as paid (passenger only). |
| `PATCH` | `/start/:id` | Yes | Start the ride (driver only). |
| `PATCH` | `/end/:id` | Yes | End the ride (driver only). Use `?force=true` to auto-drop all. |
| `POST` | `/:id/chat` | Yes | Send a chat message. |
| `DELETE` | `/` | Yes (Admin) | Delete all rides. |

### 30.4 Admin Routes — `/api/admin`

All admin routes require authentication + admin email verification.

| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/users` | List users (paginated, searchable). |
| `GET` | `/users/:id` | Get user details + ride stats. |
| `POST` | `/users/create` | Create a new user (no OTP required). |
| `PATCH` | `/users/:id` | Update user profile. |
| `DELETE` | `/users/:id` | Delete a specific user. |
| `POST` | `/users/bulk-delete` | Delete multiple users (max 100). |
| `POST` | `/users/:id/ban` | Ban a user. |
| `POST` | `/users/:id/unban` | Unban a user. |
| `PATCH` | `/users/:id/verify` | Approve KYC verification. |
| `PATCH` | `/users/:id/reject-verification` | Reject KYC verification. |
| `GET` | `/verifications/pending` | List all pending KYC submissions. |
| `GET` | `/rides` | List all rides (paginated, filterable). |
| `GET` | `/rides/:id` | Get full ride details (including chat). |
| `DELETE` | `/rides/:id` | Delete a specific ride. |
| `DELETE` | `/rides` | Delete all rides. |
| `PATCH` | `/rides/:id/cancel` | Force-cancel a ride. |
| `GET` | `/stats` | Get platform statistics. |

### 30.5 Utility Routes

| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/health` | Health check — returns `200 OK` if MongoDB is connected, `503` otherwise. |
| `GET` | `/` | Root — returns a text message confirming the API is running. |
| `GET` | `/api/config` | Returns configurable constants (max field length, max message length, max price, min ride distance, max route points, default search radius). |

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 31: Security Architecture

### 31.1 HTTP Security Headers (Helmet)

Ridify configures Helmet with the following policies:

| Header | Configuration |
|--------|--------------|
| **Content-Security-Policy** | `default-src: 'self'`, `script-src: 'self'`, `object-src: 'none'`, `upgrade-insecure-requests` |
| **Strict-Transport-Security** | `max-age: 31536000` (1 year), `includeSubDomains` |
| **X-Content-Type-Options** | `nosniff` |
| **X-Frame-Options** | `DENY` |

### 31.2 CORS Policy

- **Production:** Only origins listed in the `ALLOWED_ORIGIN` environment variable are permitted. Requests from unlisted origins are rejected.
- **Development:** Allows all origins (or configured origins) for easier testing.
- **Allowed Methods:** GET, POST, PATCH, DELETE, OPTIONS.
- **Allowed Headers:** Content-Type, Authorization, x-admin-email, x-admin-secret.
- **Credentials:** Allowed.

### 31.3 Password Security

- Passwords are hashed using **bcrypt** with a configurable number of salt rounds (default: 12).
- OTPs for login are hashed using **SHA-256** before storage, preventing plaintext OTP leaks even if the database is compromised.
- Sign-up OTPs are stored as plaintext in the temporary `OtpVerification` collection (which auto-deletes after 10 minutes).

### 31.4 Input Validation & Sanitization

- **Email validation:** Regex-based format check (`^[^\s@]+@[^\s@]+\.[a-zA-Z]{2,}$`).
- **ObjectId validation:** MongoDB `ObjectId.isValid()` check on all ID parameters.
- **Field length limits:** Configurable `MAX_FIELD_LENGTH` (default 500) enforced on names, emails, and search queries.
- **Chat sanitization:** HTML tags are removed from all chat messages, and the apps render them as plain text.
- **Regex escaping:** Admin search queries have special regex characters escaped to prevent ReDoS attacks.
- **JSON body limit:** Requests are limited to 1 MB.
- **API caching disabled:** All `/api` routes set `Cache-Control: no-store` to prevent stale data.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 32: Rate Limiting & Abuse Prevention

### 32.1 Rate Limit Tiers

| Limiter | Scope | Window | Max Requests | Applied To |
|---------|-------|--------|-------------|------------|
| **Global** | Per account (per IP when signed out) | 1 minute | 200 (400 signed out) | All routes |
| **Ride** | Per account | 1 minute | 150 | `/api/rides/*` |
| **Login** | Per IP + Email | 15 minutes | 15 failed attempts | Login, sign-up, change password |
| **OTP emails** | Per IP | 15 minutes | 100 (`OTP_RATE_LIMIT_MAX`) | OTP requests |

Signed-in people are counted per account, so students sharing campus Wi-Fi never use up each other's allowance.

### 32.2 OTP Brute Force Protection

- **Signup OTP:** Cannot request another OTP within 10 minutes of the last request. Max 5 wrong attempts.
- **Login OTP:** Cannot request another OTP within 10 minutes. Max 5 wrong OTP attempts — after that, the OTP is invalidated.
- **Login OTP Expiry:** OTPs expire after 10 minutes.

### 32.3 Optimistic Locking

Critical ride operations (request, accept, board, dropoff, arrive, start) use optimistic locking:
- Each ride document has an `optimisticLock` counter.
- Update operations include the current lock value in the query filter.
- If a concurrent modification changed the lock, the update returns null and the operation retries (up to 5 times with 20-100ms random jitter).

### 32.4 Stale Ride Auto-Cleanup

A background job runs every 10 minutes (first run 1 minute after server start) and notifies everyone affected:
- Rides with passengers that **never started** are cancelled 3 hours after departure.
- Rides that were **never ended** are closed 6 hours after their estimated driving time, so long trips are not cut off. If anyone travelled they are completed, otherwise cancelled.
- Logged as a warning: `Closed N forgotten ride(s)`.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>


<picture><source media="(prefers-color-scheme: light)" srcset="assets/manual/part-8-light.svg"/><img src="assets/manual/part-8.svg" width="100%" alt="Part VIII"/></picture>

# Part VIII: Policies & Legal

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 33: Terms of Service

### 33.1 Acceptance

By creating an account on Ridify, you agree to these Terms of Service. If you do not agree, you must discontinue use of the application immediately.

### 33.2 Eligibility

- You must be at least 18 years old to use Ridify.
- You must have a valid email address.
- If operating as a driver, you must hold a valid driver's license and adequate vehicle insurance as required by your local jurisdiction.

### 33.3 Account Responsibilities

- You are responsible for maintaining the confidentiality of your account credentials.
- You may not share your account with others.
- You are responsible for all activity that occurs under your account.
- You must provide accurate information during registration and KYC verification.

### 33.4 Ride Conduct

- Drivers must operate their vehicles safely and in compliance with all traffic laws.
- Riders must behave respectfully toward drivers and co-passengers.
- Harassment, discrimination, or threatening behavior toward any user is strictly prohibited.
- Smoking, alcohol consumption, and illegal substance use during rides is prohibited.
- Both drivers and riders must wear seatbelts where required by law.

### 33.5 Payment Terms

- Ridify calculates fare splits as a facilitation service. Actual payments are settled directly between parties.
- Ridify does not guarantee payment collection. Riders are expected to pay their computed fare promptly upon trip completion.
- Ridify does not currently charge a commission or service fee.

### 33.6 Prohibited Activities

- Manipulating the app or its API to falsify ride data, fares, or locations.
- Creating multiple accounts to circumvent bans or restrictions.
- Using the platform for commercial transportation services (e.g., operating as an unlicensed taxi).
- Uploading false or fraudulent identity documents.
- Spamming the chat system or harassing other users.
- Attempting to reverse-engineer, decompile, or exploit the Ridify software.

### 33.7 Account Suspension and Termination

- Ridify reserves the right to suspend or permanently ban any account that violates these Terms.
- Suspended users will receive an "Account suspended" message when attempting to log in.
- You may delete your own account at any time via Profile → Delete Account. This action is irreversible.

### 33.8 Limitation of Liability

- Ridify is a platform that connects drivers and riders. It is not a transportation company.
- Ridify does not guarantee the safety, quality, or legality of rides.
- Ridify is not liable for any accidents, injuries, property damage, or losses that occur during rides.
- Users participate in rides at their own risk.

### 33.9 Modifications

Ridify reserves the right to modify these Terms at any time. Continued use of the platform after modifications constitutes acceptance of the updated Terms.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 34: Privacy Policy

### 34.1 Information We Collect

| Data Type | What We Collect | Why |
|-----------|----------------|-----|
| **Account Data** | Name, email, age, password (hashed). | To create and manage your account. |
| **Location Data** | GPS coordinates during ride creation, search, and live tracking. | To match rides, display maps, and enable real-time tracking. |
| **Identity Documents** | Government-issued ID photos (uploaded to Google Drive). | For KYC verification to build community trust. |
| **Ride Data** | Routes, pickup/dropoff locations, fares, timestamps, passenger lists. | To facilitate ride-sharing and cost-splitting. |
| **Chat Messages** | Text messages sent within ride chat rooms. | To enable in-ride communication. |
| **Device Data** | IP address (for rate limiting). | To prevent abuse and ensure security. |

### 34.2 How We Use Your Data

- **Ride Matching:** Your pickup and destination coordinates are compared against driver routes to find compatible rides.
- **Live Tracking:** During active rides, the driver's GPS position is shared with co-passengers via Socket.IO.
- **Communication:** Chat messages are stored in the ride document and visible to all ride participants.
- **Security:** IP addresses are used for rate limiting. Email addresses are used for OTP delivery and admin identification.

### 34.3 Data Sharing

- **With Co-Passengers and Drivers:** Your name, verification status, and ride-specific details (pickup, dropoff, fare) are shared with other participants in your ride.
- **With Admins:** Admins can view all user profiles, ride data, and KYC documents.
- **With Third Parties:**
  - **EmailJS:** Your email address is sent to EmailJS to deliver OTP emails.
  - **Google Drive:** Your KYC document is uploaded to Google Drive via Google Apps Script.
  - **OSRM / Nominatim:** Your requested pickup and destination coordinates are sent to these open-source services for route calculation and geocoding. These services are operated by the OpenStreetMap community.
- **We do not sell your personal data** to advertisers or third-party marketers.

### 34.4 Data Retention

| Data | Retention Period |
|------|-----------------|
| **Active user accounts** | Retained indefinitely until the user deletes their account. |
| **Completed/Cancelled rides** | Auto-deleted 30 days after the last update (MongoDB TTL index). |
| **OTP verification records** | Auto-deleted 10 minutes after creation (MongoDB TTL index). |
| **KYC documents** | Stored on Google Drive. Not automatically deleted. Admins can manually remove rejected documents. |
| **Chat messages** | Deleted with the ride document (30 days after completion). |
| **Server logs** | Retained per your server deployment's logging configuration. |

### 34.5 Your Rights

- **Access:** You can view your profile data at any time via Profile → View Profile.
- **Correction:** You can update your name and age via Profile → Edit Profile.
- **Deletion:** You can delete your entire account via Profile → Delete Account. This removes your user record and cancels all active rides.
- **Portability:** Contact the platform administrator to request an export of your data.

### 34.6 Security Measures

- Passwords are hashed with bcrypt (12 rounds).
- Login OTPs are hashed with SHA-256.
- JWT tokens are stored in encrypted device storage.
- API communications use HTTPS in production (enforced by `upgrade-insecure-requests` CSP directive).
- Rate limiting prevents brute-force attacks.
- Helmet security headers protect against common web vulnerabilities.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 35: Community Guidelines

### 35.1 Be Respectful

Treat every user — driver, rider, and co-passenger — with courtesy and respect. Ridify is a shared community platform.

### 35.2 Be Punctual

- **Drivers:** Start your ride on time. Riders are counting on you.
- **Riders:** Be at your pickup location when the driver arrives. Don't keep the driver (and other co-passengers) waiting.

### 35.3 Be Honest

- Set fair and reasonable fares.
- Provide accurate pickup and drop-off locations.
- Pay the full computed fare promptly after being dropped off.
- Do not submit fraudulent verification documents.

### 35.4 Be Safe

- Drivers: ensure your vehicle is in safe operating condition.
- Follow all traffic laws and speed limits.
- Do not drive under the influence of drugs or alcohol.
- Share your ride details with a trusted contact if you feel more comfortable.

### 35.5 Reporting Violations

If you experience or witness a violation of these guidelines:
- Contact a platform administrator via the contact information in [Chapter 40](#chapter-40-contact--support).
- Provide the ride ID, user email, and a description of the incident.
- Admins can ban violating users and force-cancel problematic rides.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 36: Data Retention & Deletion

### 36.1 Automatic Data Lifecycle

| Stage | What Happens | Timeline |
|-------|-------------|----------|
| **OTP Created** | OTP record exists in `otpverifications` collection. | Auto-deleted after **10 minutes** (MongoDB TTL). |
| **Ride Active** | Full ride data retained with real-time updates. | Indefinite while active. |
| **Ride Completed/Cancelled** | Ride data retained for history access. | Auto-deleted after **30 days** (MongoDB TTL on `updatedAt`). |
| **Account Deleted** | User record purged; active rides cancelled; requests removed. | Immediate and irreversible. |

### 36.2 Manual Deletion by Admins

Admins have the ability to:
- Delete individual users (cascades to their rides).
- Delete individual rides.
- Wipe all rides from the database.
- Wipe all users (except themselves) and all rides.

### 36.3 Important Note on Archiving

The codebase includes a policy comment noting that before production deployment, an **archive job** should be implemented to copy completed/cancelled rides to a `ride_archive` collection before TTL deletion. This ensures ride history is preserved for regulatory or analytics purposes.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>


<picture><source media="(prefers-color-scheme: light)" srcset="assets/manual/part-9-light.svg"/><img src="assets/manual/part-9.svg" width="100%" alt="Part IX"/></picture>

# Part IX: Reference

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 37: Troubleshooting Guide

### 37.1 Authentication Issues

| Problem | Cause | Solution |
|---------|-------|----------|
| "Email already registered. Please log in." | You're trying to sign up with an email that already has an account. | Use the Login screen instead. |
| "User not registered. Please sign up first." | You're trying to log in with an email that doesn't have an account. | Use the Sign Up flow instead. |
| "Invalid OTP" | The OTP you entered doesn't match. | Check your email for the most recent OTP. Make sure you didn't enter a previous OTP. |
| "OTP has expired" | More than 10 minutes passed since the OTP was sent. | Request a new OTP. |
| "Too many wrong attempts" | You entered 5 incorrect OTPs. | Request a new OTP and enter it carefully. |
| "Please wait N minute(s) before requesting another OTP" | You requested an OTP too recently. | Wait for the cooldown period to expire (10 minutes). |
| "Your account has been suspended" | An admin has banned your account. | Contact the platform administrator. |
| "Only emails from @domain are allowed" | Your organization restricts registrations to specific email domains. | Use an email from the allowed domain. |
| "New password must be different" | You're trying to change your password to the same one. | Choose a genuinely different password. |
| "Incorrect current password" | The password you entered as "current" doesn't match. | Enter your actual current password. |

### 37.2 Ride Search Issues

| Problem | Cause | Solution |
|---------|-------|----------|
| No rides found | No drivers have published rides matching your route, time, and vehicle preference. | Try widening your time window, removing the vehicle filter, or checking back later. |
| Ride disappeared from results | The ride was cancelled, started, or filled while you were browsing. | This is expected real-time behavior. Search again for updated results. |
| "Missing coordinates" error | The search was submitted without valid GPS coordinates. | Ensure you selected both pickup and destination on the map. |
| Fare seems too high/low | The fare is proportional to your segment distance vs. the total route. | This is normal — short segments cost less, long segments cost more. |

### 37.3 Ride Request Issues

| Problem | Cause | Solution |
|---------|-------|----------|
| "You cannot request your own ride" | You're trying to join a ride you created. | You can only be a rider on someone else's ride. |
| "This ride has expired" | The ride's departure time + 15 minutes has passed. | Search for a newer ride. |
| "You have already requested or joined this ride" | Duplicate request prevention. | Wait for the driver to respond to your existing request. |
| "You were already declined for this ride" | The driver previously declined your request. | Find a different ride. |
| "You were removed from this ride" | The driver kicked you. | Find a different ride. |
| "Capacity exceeded for this segment" | The seats on your specific route segment are full. | Try requesting fewer seats or find another ride. |
| "Concurrent modification detected. Please retry." | Another request was being processed simultaneously. | The system retries automatically (up to 5 times). If you still see this, try again manually. |

### 37.4 Live Tracking Issues

| Problem | Cause | Solution |
|---------|-------|----------|
| Driver's position not updating | WebSocket connection lost or driver's GPS is off. | Check your internet connection. The driver may have entered an area with poor GPS/data. The system will auto-reconnect. |
| Map not loading | No connection, or the map server is slow. | Ensure you have internet connectivity. Try scrolling/zooming the map to trigger tile loading. |
| "Physical car is full!" error when boarding | The total seats currently occupied by boarded passengers equals `totalSeats`. | A passenger must be dropped off before another can board. |

### 37.5 Admin Panel Issues

| Problem | Cause | Solution |
|---------|-------|----------|
| Admin tab not visible | Your email is not in the `ADMIN_EMAILS` environment variable. | Contact the server administrator to add your email. |
| "Cannot delete your own admin account" | The bulk delete endpoint protects admin self-deletion. | This is a safety feature. Delete other users or use single-user delete for non-admin accounts. |
| "Email cannot be updated" | Email changes are blocked due to database cascade complexities. | This is by design. Users must create new accounts if they need a different email. |

### 37.6 Connection & Network Issues

| Problem | Cause | Solution |
|---------|-------|----------|
| "Too many requests, please slow down" | You've exceeded the global rate limit (200 req/min). | Wait a moment and try again. |
| "Too many attempts" | 15 wrong logins or codes for one account in 15 minutes. | Wait 15 minutes. |
| Socket disconnects frequently | Mobile data instability, NAT timeouts. | The app auto-reconnects with generous ping settings (25s interval, 20s timeout). Ensure you have stable connectivity. |
| Events not received in real-time | Socket room membership lost after reconnect. | The app uses dual-channel emission (room + direct). If still missing events, close and reopen the ride screen. |

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 38: Frequently Asked Questions (FAQ)

### General

**Q: Is Ridify free to use?**
A: Yes. There are no fees for creating an account, searching for rides, or offering rides. Ridify does not charge a commission on fares.

**Q: Can I use Ridify for daily commuting?**
A: Absolutely! Ridify is ideal for daily commutes. Offer your ride up to 7 days ahead, and people going your way can ask to join.

**Q: Do I need to be KYC verified?**
A: KYC is optional but recommended. Being verified shows a ✅ badge next to your name, which builds trust with other users.

### For Riders

**Q: How is my fare calculated?**
A: Your fare is proportional to the distance you travel. If you travel 40% of the driver's total route, you pay approximately 40% of the total fare.

**Q: Do I pay through the app?**
A: No. The app calculates the exact fare split, but payment is settled directly between you and the driver — cash, UPI, Venmo, bank transfer, or any method you both agree on.

**Q: What if the driver doesn't show up?**
A: If the driver cancels the ride, you'll be notified immediately. If the ride is still in `available` or `accepted` status and the departure time passes, the ride automatically expires after 15 minutes.

**Q: Can I request multiple rides simultaneously?**
A: Yes. As soon as one driver accepts you, your requests for other rides at the same time are withdrawn for you.

**Q: What if I need to cancel after the driver accepted me?**
A: Open the ride and cancel from the **…** menu before it starts. After that, write to the driver in the chat.

### For Drivers

**Q: How do I set the right fare?**
A: Consider your total trip cost (fuel, tolls, wear) and set a fare that is reasonable to split among 2-4 passengers. Ridify splits the fare proportionally based on distance.

**Q: Can passengers board and alight at different points?**
A: Yes, if you set your route preference to **Flexible**. This allows multiple riders to use the same seat on non-overlapping segments of your route.

**Q: What's the maximum number of seats I can offer?**
A: One on a bike, four in a sedan and six in an SUV.

**Q: What happens if a passenger doesn't pay?**
A: The system logs unpaid passengers, but payment enforcement is currently outside the app. Settle any disputes directly with the passenger.

**Q: Can I cancel a ride after passengers have been accepted?**
A: Yes. All accepted passengers and pending requesters will be notified immediately.

**Q: How far in advance can I schedule a ride?**
A: Up to 7 days in advance.

### Technical

**Q: What happens if I lose internet during a ride?**
A: The app maintains a persistent WebSocket connection with generous timeouts (25s ping interval, 20s timeout). If you lose connectivity, the app will auto-reconnect when your connection is restored. Location data will resume broadcasting.

**Q: Is my data encrypted?**
A: Passwords are hashed with bcrypt (12 rounds). Login OTPs are hashed with SHA-256. JWT tokens are stored in encrypted device storage. In production, all API communication uses HTTPS.

**Q: How long is ride data kept?**
A: Active rides are retained indefinitely. Completed and cancelled rides are automatically deleted 30 days after their last update.

**Q: Can multiple people use the same account?**
A: No. Account sharing is prohibited per the Terms of Service.

**Q: What vehicles are supported?**
A: Bike, Sedan, and SUV. This is an identifier for riders to know what type of vehicle to expect.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 39: Glossary of Terms

| Term | Definition |
|------|------------|
| **Access Token** | A short-lived JWT token (15 min) used to authenticate API requests. |
| **Admin** | A platform moderator with elevated privileges, identified by email in `ADMIN_EMAILS`. |
| **bcrypt** | A password hashing algorithm used by Ridify with 12 salt rounds. |
| **Co-Passenger** | An accepted rider on a shared ride. All accepted riders are co-passengers of each other. |
| **Driver** | A user who creates and offers a ride. Also referred to as the ride owner. |
| **EmailJS** | Third-party service used to send OTP emails. |
| **Fare Split** | The proportional division of the total ride fare based on each rider's segment distance. |
| **Flutter** | Google's UI toolkit for building cross-platform mobile applications. Used for Ridify's frontend. |
| **GeoJSON** | A format for encoding geographic data. Used for the `pickupCoords` field with a `2dsphere` index. |
| **Helmet** | Express middleware that sets various HTTP headers for security. |
| **JWT** | JSON Web Token — a compact, URL-safe token format used for authentication. |
| **KYC** | Know Your Customer — an identity verification process requiring government ID upload. |
| **Nominatim** | An OpenStreetMap service for geocoding (address ↔ coordinates conversion). |
| **Optimistic Locking** | A concurrency control method where the `optimisticLock` counter prevents conflicting simultaneous updates. |
| **OSRM** | Open Source Routing Machine — calculates driving routes and returns GPS polylines. |
| **OTP** | One-Time Password — a 6-digit code sent via email for account verification. |
| **Provider** | Flutter's reactive state management solution used throughout the Ridify frontend. |
| **Rate Limiting** | Restricting the number of API requests a user/IP can make in a given time window. |
| **Refresh Token** | A long-lived token (7 days) used to obtain new access tokens without re-authentication. |
| **Rider** | A user who searches for and joins an existing ride. |
| **Route Path** | An ordered array of `{lat, lng}` coordinates representing the driver's planned route. |
| **Route Preference** | The driver's setting for how flexible pickup/drop-off locations can be along the route. |
| **Segment** | A portion of the route path between a rider's pickup index and drop-off index. |
| **SHA-256** | A cryptographic hash function used to hash login OTPs before database storage. |
| **Socket.IO** | A library enabling real-time, bidirectional communication between client and server. |
| **Sweep-Line Algorithm** | An algorithm that checks seat availability per-segment rather than globally, enabling efficient capacity management for overlapping rider segments. |
| **TTL Index** | A MongoDB index that automatically deletes documents after a specified time period. |
| **WebSocket** | A protocol providing full-duplex communication channels over a single TCP connection. Used via Socket.IO. |

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Chapter 40: Contact & Support

### 40.1 Getting Help

If you encounter any issues not covered in this manual:

1. **In-App:** Check the Troubleshooting Guide (Chapter 37) and FAQ (Chapter 38).
2. **Email:** Contact the platform administrator at the email address provided by your organization.
3. **GitHub:** For bug reports, visit the Ridify repository:
   - **Repository:** [github.com/priyanshusharan-cmd/ridify](https://github.com/priyanshusharan-cmd/ridify)
   - **Issues:** Submit bug reports or feature requests via GitHub Issues.

### 40.2 Contributing

Ridify is not open-source software. All rights are reserved. You may view the code and run it on your own computer to learn from it, but you may not reuse it, share copies of it or present it as your own work without written permission. Bug reports, ideas and pull requests are welcome on GitHub. The [LICENSE](LICENSE) explains the terms for contributions.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Appendix A: Complete Environment Variable Reference

This appendix documents every environment variable used by the Ridify backend server. All variables are configured in the `backend/.env` file.

### A.1 Server & Database

| Variable | Required? | Default | Description |
|----------|----------|---------|-------------|
| `PORT` | No | `5001` | The TCP port the HTTP server listens on. |
| `NODE_ENV` | No | `development` | Runtime environment. Set to `production` for production deployments. In production, CORS is strictly enforced and error messages are generic. |
| `MONGO_URI` | ✅ Yes | — | MongoDB connection string. Supports both local MongoDB instances (`mongodb://localhost:27017/ridify`) and MongoDB Atlas cloud clusters (`mongodb+srv://...`). |

### A.2 JWT Authentication

| Variable | Required? | Default | Description |
|----------|----------|---------|-------------|
| `JWT_SECRET` | ✅ Yes | — | Secret key for signing JWT access tokens. Must be a strong random string (recommended: 64 bytes hex). Generate with: `node -e "console.log(require('crypto').randomBytes(64).toString('hex'))"` |
| `JWT_REFRESH_SECRET` | ✅ Yes | — | Separate secret key for signing JWT refresh tokens. Must be different from `JWT_SECRET`. Generate with the same command as above. |
| `JWT_EXPIRES_IN` | No | `24h` | How long access tokens remain valid. Accepts values like `15m`, `1h`, `24h`, `7d`. |
| `JWT_REFRESH_EXPIRES_IN` | No | `7d` | How long refresh tokens remain valid before requiring re-authentication. |

### A.3 App Security & Admin

| Variable | Required? | Default | Description |
|----------|----------|---------|-------------|
| `ADMIN_EMAILS` | ✅ Yes | — | Comma-separated list of email addresses that have admin privileges. These users can access the Admin Panel, manage users, and moderate rides. Example: `admin@example.com,moderator@example.com` |
| `ADMIN_SECRET` | ✅ Yes | — | A secret string used for admin API authentication via the `x-admin-secret` header. Generate with: `node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"` |
| `ALLOWED_ORIGIN` | No | `*` | Comma-separated list of allowed CORS origins. In production, set this to your frontend's URL. Set to `*` for mobile-only deployments (mobile apps don't send CORS origin headers). |

### A.4 Security Tuning

| Variable | Required? | Default | Description |
|----------|----------|---------|-------------|
| `BCRYPT_ROUNDS` | No | `12` | Number of bcrypt salt rounds for password hashing. Higher values are more secure but slower. 12 is a good balance. |
| `MAX_FIELD_LENGTH` | No | `500` | Maximum character length for text fields (names, emails, search queries). Prevents oversized inputs. |
| `LOG_LEVEL` | No | `debug` | Winston logger level. Options: `debug`, `info`, `warn`, `error`. In production, set to `info` or `warn`. |

### A.5 Socket.IO Configuration

| Variable | Required? | Default | Description |
|----------|----------|---------|-------------|
| `SOCKET_PING_INTERVAL` | No | `25000` (25s) | How frequently the Socket.IO server pings connected clients (in milliseconds). Higher values are more tolerant of poor mobile connections but detect disconnections slower. |
| `SOCKET_PING_TIMEOUT` | No | `20000` (20s) | How long the server waits for a pong response before considering the client disconnected (in milliseconds). Must be less than `SOCKET_PING_INTERVAL`. |

### A.6 Ride Configuration

| Variable | Required? | Default | Description |
|----------|----------|---------|-------------|
| `MAX_ROUTE_POINTS` | No | `500` | Maximum number of GPS coordinates stored in a ride's `routePath` array. Routes with more points are automatically downsampled. Higher values provide more accurate route matching but increase database storage and query time. |
| `MIN_RIDE_DISTANCE_KM` | No | `1.5` | Minimum trip distance (in kilometers) for a rider's segment to be considered a valid match. Prevents trivially short ride matches. |
| `SEARCH_RADIUS_DEFAULT_M` | No | `2000` | Default search radius (in meters) for matching pickup/dropoff points to the driver's route. A rider's pickup/dropoff must be within this distance of the closest route point. |
| `SEARCH_TIME_WINDOW_MS` | No | `3600000` (1 hour) | Maximum time difference (in milliseconds) between the rider's search time and the ride's departure time for a match. Default is 1 hour. |
| `CHAT_MAX_LENGTH` | No | `1000` | Maximum character length for a single chat message. Messages exceeding this length are rejected. |
| `MAX_FARE` | No | `9999` | Maximum fare (in ₹) that a driver can set for a ride. Prevents unreasonable fare entries. |

### A.7 Email Configuration (EmailJS)

| Variable | Required? | Default | Description |
|----------|----------|---------|-------------|
| `EMAILJS_SERVICE_ID` | ✅ Yes | — | Your EmailJS service ID. Found in your EmailJS dashboard under Email Services. |
| `EMAILJS_TEMPLATE_ID` | ✅ Yes | — | The ID of the email template configured in EmailJS for OTP delivery. The template should have a `{{otp}}` variable placeholder. |
| `EMAILJS_PUBLIC_KEY` | ✅ Yes | — | Your EmailJS public API key. Found in your EmailJS dashboard under Account → API Keys. |
| `EMAILJS_PRIVATE_KEY` | ✅ Yes | — | Your EmailJS private API key. Used for server-side API authentication. |

### A.8 Google Apps Script (KYC Upload)

| Variable | Required? | Default | Description |
|----------|----------|---------|-------------|
| `GOOGLE_APPS_SCRIPT_URL` | ✅ Yes | — | The deployed URL of your Google Apps Script web app that handles KYC document uploads to Google Drive. The script receives a JSON payload with `filename` and `base64` fields and returns `{ status: 'success', url: '<drive_url>' }`. |

### A.9 Domain Restriction

| Variable | Required? | Default | Description |
|----------|----------|---------|-------------|
| `ALLOWED_EMAIL_DOMAIN` | No | *(empty)* | If set, only email addresses ending with `@<this_domain>` can register. Useful for university or corporate deployments. Example: `university.edu`. Leave empty to allow any email domain. |

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Appendix B: Server Deployment Guide

### B.1 Prerequisites

| Software | Version | Purpose |
|----------|---------|---------|
| Node.js | 20+ | Backend runtime |
| npm | 9+ | Package manager |
| MongoDB | 7.x | Database (local or MongoDB Atlas) |
| Flutter SDK | 3.x | Frontend build tool |
| Git | Any | Version control |

### B.2 Backend Deployment Steps

```bash
# 1. Clone the repository
git clone https://github.com/priyanshusharan-cmd/ridify.git
cd ridify/backend

# 2. Install dependencies
npm install

# 3. Configure environment
cp .env.example .env
# Edit .env with your actual values (see Appendix A)

# 4. Verify required environment variables
# The server checks for JWT_SECRET, JWT_REFRESH_SECRET, MONGO_URI,
# ADMIN_SECRET, and ADMIN_EMAILS on startup. It exits with an error
# if any are missing or contain placeholder values.

# 5. Start the server
node server.js
# Server will log: 🚀 Server running on http://<your-ip>:<port>
```

### B.3 Frontend Build & Run

```bash
cd ridify/frontend

# 1. Install Flutter dependencies
flutter pub get

# 2. Create frontend environment file
echo 'BASE_URL=http://<your-server-ip>:<port>' > .env
# For Android emulator pointing to host: http://10.0.2.2:5001
# For physical device on same network: http://<lan-ip>:5001

# 3. Run the app
flutter run
```

### B.4 Production Considerations

| Concern | Recommendation |
|---------|---------------|
| **HTTPS** | Place the Node.js server behind a reverse proxy (nginx, Caddy) with TLS certificates. The Helmet middleware's `upgrade-insecure-requests` CSP directive encourages HTTPS. |
| **Database** | Use MongoDB Atlas for managed hosting with automatic backups, or configure replica sets for local deployments. |
| **Process Management** | Use PM2 or systemd to keep the Node.js process running and auto-restart on crashes. |
| **CORS** | Set `ALLOWED_ORIGIN` to your specific frontend URL(s). Never use `*` in production for web clients. |
| **Logging** | Set `LOG_LEVEL=info` or `LOG_LEVEL=warn` in production to reduce log volume. |
| **Rate Limiting** | The default limits (see [Chapter 32](#chapter-32-rate-limiting--abuse-prevention)) are suitable for moderate traffic. Adjust for larger deployments. |
| **Stale Ride Cleanup** | The built-in cleanup job runs every 30 minutes. For production, consider implementing a dedicated ride archival job before TTL deletion. |
| **Monitoring** | Use the `/health` endpoint for uptime monitoring (returns 200 when MongoDB is connected, 503 otherwise). |

### B.5 EmailJS Setup Guide

1. Create an account at [emailjs.com](https://www.emailjs.com/).
2. Add an Email Service (e.g., Gmail, Outlook).
3. Create an Email Template with the following structure:
   ```
   Subject: Your Ridify OTP
   Body: Your OTP code is: {{otp}}
   ```
4. Note down the Service ID, Template ID, Public Key, and Private Key.
5. Add these to your `.env` file.

### B.6 Google Apps Script Setup Guide

1. Open [Google Apps Script](https://script.google.com/).
2. Create a new project.
3. Write a `doPost(e)` function that:
   - Accepts `{ filename, base64 }` as JSON input.
   - Decodes the Base64 data.
   - Creates a file in a designated Google Drive folder.
   - Returns `{ status: 'success', url: '<shareable_drive_url>' }`.
4. Deploy as a Web App with access set to "Anyone".
5. Copy the deployment URL and add it to your `.env` as `GOOGLE_APPS_SCRIPT_URL`.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Appendix C: Complete Screen Inventory

This appendix catalogs every screen in the Ridify Flutter application, its file location, and its purpose.

| Screen | File | What it's for |
|--------|------|---------|
| **Opening, log in, sign up, home** | `root_screen.dart` | One page with one film underneath, so nothing cuts between them. |
| **Log in and sign up form** | `auth_form.dart` | Password or email code, and new accounts. |
| **Tabs** | `home_screen.dart` | Holds Home, Rides, History and Account, and the live connection. |
| **Home** | `home_tab.dart` | Where to?, next ride, Offer a ride, earned and spent. |
| **Rides** | `rides_tab.dart` | Everything running or still to come. |
| **History** | `ride_history_screen.dart` | Finished rides, and who travelled. |
| **Account** | `profile_screen.dart` | Name, age, password, verification, log out, delete. |
| **Place search** | `place_search_screen.dart` | Type a place, use where you are, or go to the map. |
| **Map picker** | `map_picker_screen.dart` | Move the map under the pin. |
| **Find a ride** | `find_ride_screen.dart` | Route, walking distance, date, time and seats. |
| **Available rides** | `results_screen.dart` | The live list, with sort and filter. |
| **Offer a ride** | `offer_ride_screen.dart` | Everything about your ride on one page. |
| **Ride detail** | `requests_screen.dart` | Your ride and the people who asked to join. |
| **Live ride** | `live_tracking_screen.dart`, `live_panels.dart` | Before the start, the map, and every step until the end. |
| **Chat** | `chat_screen.dart` | One chat for everyone in the ride. |
| **Ride finished** | `done_page.dart`, `driver_completing_screen.dart`, `rider_completing_screen.dart` | What was earned or what to pay. |
| **Admin** | `admin_panel_screen.dart` | Overview, users, rides and ID checks. |

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Appendix D: Frontend Service Layer Reference

### D.1 Services Overview

| Service | File | Purpose |
|---------|------|---------|
| **API Client** | `api_client.dart` | Centralized HTTP client with automatic JWT token attachment, silent refresh on 401, and base URL configuration. |
| **Auth Service** | `auth_service.dart` | Handles signup OTP requests, registration, login (password/OTP), logout, and password change API calls. |
| **Token Service** | `token_service.dart` | Manages secure storage of access and refresh tokens using `flutter_secure_storage`. |
| **Ride Service** | `ride_service.dart` | All ride-related API calls: create, search, request, accept, decline, kick, arrive, board, dropoff, pay, start, end, chat. |
| **Admin Service** | `admin_service.dart` | Admin API calls: list/create/update/delete users, list/delete rides, ban/unban, verify/reject KYC, get stats. |
| **Chat Service** | `chat_service.dart` | Sends chat messages via REST API (Socket.IO handles real-time delivery). |
| **Location Service** | `location_service.dart` | Manages GPS permissions, gets current location, and streams location updates for live tracking. |
| **Weather Service** | `weather_service.dart` | The weather on the way, from Open-Meteo. |
| **Place Search Service** | `place_search_service.dart` | Finds places by name via the Nominatim API. |
| **Addresses** | `location_service.dart` | Reverse geocoding: converts GPS coordinates to human-readable addresses via the Nominatim API. |
| **Config Service** | `config_service.dart` | Fetches server configuration (max field lengths, max fares, etc.) from the `/api/config` endpoint. |
| **Health Service** | `health_service.dart` | Checks server health via the `/health` endpoint. Used to verify connectivity on app startup. |

### D.2 API Client Architecture

The API Client (`api_client.dart`) is the backbone of all HTTP communication:

1. **Base URL:** Loaded from the frontend `.env` file.
2. **Token Management:** Every request automatically includes the `Authorization: Bearer <accessToken>` header.
3. **Silent Refresh:** If a request returns HTTP 401 (Unauthorized), the client:
   - Attempts to refresh the access token using the stored refresh token.
   - If refresh succeeds, retries the original request with the new token.
   - If refresh fails, redirects the user to the Login screen.
4. **Error Handling:** Network errors, timeouts, and server errors are caught and surfaced to the UI layer.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Appendix E: Advanced Troubleshooting Scenarios

### E.1 Ride Shows "Available" But No One Can Request

**Possible causes:**
- The ride has expired (`expiresAt` is in the past). The ride remains in the database but is filtered out of search results.
- The `routePath` has fewer than 2 points, which is invalid.
- The ride's departure time doesn't fall within any searcher's time window.

**Resolution:** Check the ride's `expiresAt` field. If expired, the driver should create a new ride.

### E.2 Optimistic Lock Conflicts Occur Frequently

**Possible cause:** High concurrency — many users are simultaneously requesting or being accepted on the same ride.

**Resolution:** This is expected behavior under heavy load. The system retries automatically up to 5 times with random jitter (20-100ms). If conflicts persist, it may indicate that the MongoDB instance is experiencing write contention. Consider upgrading your database tier or reducing the number of concurrent operations per ride.

### E.3 Chat Messages Not Delivering

**Possible causes:**
1. The recipient lost their Socket.IO room membership due to a mobile data reconnect.
2. The ride has been completed or cancelled (chat is disabled on these statuses).
3. The sender is not a driver, accepted passenger, or boarded passenger.

**Resolution:** Ridify uses dual-channel emission (ride room + personal room) to mitigate cause 1. If messages are still missing, the user should close and reopen the chat screen. Check that the ride status is still active.

### E.4 Driver Location Not Updating on Rider's Map

**Possible causes:**
1. The driver's GPS is turned off or set to low-accuracy mode.
2. The driver's internet connection dropped.
3. The location update cooldown (1.5 seconds) is being enforced.
4. The Socket.IO server verified that the emitting user is not the ride's driver and silently dropped the update.

**Resolution:** Ensure the driver has GPS enabled in high-accuracy mode with a stable internet connection. The rider can send a `request_driver_location` event by tapping the refresh button on the map.

### E.5 KYC Document Upload Fails

**Possible causes:**
1. The `GOOGLE_APPS_SCRIPT_URL` environment variable is not set.
2. The Google Apps Script web app is not properly deployed or has an error.
3. Network connectivity between the Ridify backend and Google's servers is interrupted.
4. The document image exceeds the 1 MB JSON body limit (extremely large photos).

**Resolution:** Check the server logs for the specific error message. Verify the Google Apps Script URL is correct and the script is deployed with "Anyone" access. If the upload fails, the user's verification status is automatically reset to `none`, allowing them to retry.

### E.6 Ride Stuck in "Started" Status

**Possible cause:** The driver force-closed the app without ending the trip, or lost connectivity permanently.

**Resolution:** The server runs a **stale ride cleanup job** every 10 minutes. A ride still `started` 6 hours after its estimated driving time is closed automatically. Admins can also force-cancel the ride from the Admin Panel at any time.

### E.7 Passenger Shows Wrong Name

**Possible cause:** The passenger updated their profile name after requesting/joining the ride. The cascade should have updated it, but if the cascade failed (e.g., a save error on one of many rides), stale data may remain.

**Resolution:** The admin can trigger a name update via the Admin Panel's user edit feature, which re-cascades the name across all rides.

### E.8 Server Crashes on Startup

**Possible causes:**
1. Missing required environment variables (`JWT_SECRET`, `JWT_REFRESH_SECRET`, `MONGO_URI`, `ADMIN_SECRET`, `ADMIN_EMAILS`).
2. Environment variables contain placeholder values like `your-` or `example.com`.
3. MongoDB is not running or the connection string is incorrect.

**Resolution:** The server checks for these on startup and prints the specific missing variables before exiting: `FATAL: Missing or placeholder env vars: <list>`. Fix the `.env` file and restart.

### E.9 Users Cannot Register (Specific Email Domain Only)

**Possible cause:** The `ALLOWED_EMAIL_DOMAIN` environment variable is set to a specific domain (e.g., `university.edu`), and the user is trying to register with an email from a different domain.

**Resolution:** If intentional (e.g., a university deployment), inform the user they must use their institutional email. If unintentional, clear the `ALLOWED_EMAIL_DOMAIN` variable and restart the server.

### E.10 Ride Auto-Deleted Before User Could View History

**Possible cause:** Completed and cancelled rides are automatically deleted 30 days after their last update via a MongoDB TTL index on the `updatedAt` field (partitioned to only affect `completed` and `cancelled` rides).

**Resolution:** This is by design. For production deployments, implement an archive job that copies ride data to a separate `ride_archive` collection before TTL deletion. The codebase includes a policy comment about this: *"ACTION REQUIRED before production: implement archive job that copies to ride_archive collection."*

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>



## Appendix G: Accessibility & Usability Best Practices

### G.1 For Users with Visual Impairments

Ridify's Flutter frontend uses semantic widgets that are compatible with screen readers:
- All interactive buttons have descriptive labels.
- Map interactions provide haptic feedback on tap.
- Color contrast ratios meet WCAG 2.1 AA standards.

### G.2 For Users with Limited Connectivity

Ridify is designed to work gracefully under poor network conditions:

| Feature | Offline Behavior |
|---------|-----------------|
| **Login** | Requires internet. Cached tokens allow re-opening the app without re-authenticating. |
| **Ride Search** | Requires internet to query the server. Cached results are not displayed. |
| **Live Tracking** | Driver location updates pause when connectivity drops and resume automatically upon reconnection. |
| **Chat** | Messages are sent when connectivity is restored. The app does not display unsent messages. |
| **Map** | Road data is kept on the phone for up to 30 days, so places you looked at before still show. |

### G.3 For Users Unfamiliar with Technology

The following design choices make Ridify accessible to non-technical users:

1. **Clear iconography:** Every action button uses universally understood icons (➕ for Add, ✕ for Cancel, ✓ for Confirm).
2. **One thing at a time:** Home asks one question, and a running ride has one big button for the next step.
3. **Error messages in plain language:** Instead of HTTP status codes, users see messages like "Please wait 5 minutes before requesting another OTP" rather than "HTTP 429 Rate Limited."
4. **Visual status indicators:** Ride statuses use color-coded badges — green for active, yellow for pending, red for cancelled.
5. **Confirmation dialogs:** Destructive actions (Delete Account, Cancel Ride, Kick Passenger) always require a confirmation tap.

### G.4 Internationalization (i18n)

The current version of Ridify uses English for all user-facing text. The Flutter frontend is built with i18n-ready architecture — all user-facing strings can be extracted to ARB (Application Resource Bundle) files for translation into other languages in future releases.

### G.5 Font & Text Sizing

- Ridify uses the device's system font size settings. Users who increase their device's font size will see larger text throughout the app.
- All text elements use scalable font units (sp) rather than fixed pixel sizes.
- Long text (addresses, names) is automatically truncated with ellipsis to prevent layout overflow.

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Appendix H: Performance Optimization Tips

### H.1 For Drivers

| Tip | Why It Helps |
|-----|-------------|
| **Keep GPS set to "High Accuracy"** | Ensures smooth, accurate location updates on the map. Battery-saving GPS modes may cause jumpy tracking. |
| **Close unused apps** | Frees RAM for Ridify to maintain its WebSocket connection without being killed by the OS. |
| **Use Wi-Fi when creating rides** | Route calculation (OSRM) downloads the full route polyline, which can be several KB. |
| **Limit route length** | Very long routes (cross-country) generate large `routePath` arrays. The server caps at 500 points, but shorter routes provide faster search matching. |

### H.2 For Riders

| Tip | Why It Helps |
|-----|-------------|
| **Set precise pickup/destination** | The more accurate your coordinates, the better the route matching algorithm works. Use the map tap rather than address search for precision. |
| **Use specific vehicle filters** | Filtering by vehicle type reduces the number of rides the server needs to process. |
| **Don't leave the search screen idle** | The global search room keeps your WebSocket connection busy with updates. Leave the screen when you've found a ride. |

### H.3 For Server Administrators

| Optimization | Impact |
|-------------|--------|
| **MongoDB Index Maintenance** | Run `db.rides.getIndexes()` periodically to verify all expected indexes exist. Missing indexes cause slow queries. |
| **Reduce `MAX_ROUTE_POINTS`** | Lower values (e.g., 200) reduce database document size and speed up the sweep-line algorithm, at the cost of slightly less precise route matching. |
| **Tune `SEARCH_RADIUS_DEFAULT_M`** | Smaller radius = fewer matches but faster search. Larger radius = more matches but slower. 2,000m is a good default for urban areas; increase for rural. |
| **Use MongoDB Atlas** | Atlas provides automatic scaling, backups, and performance insights. The free tier (M0) supports up to 500 concurrent connections. |
| **Enable PM2 Cluster Mode** | For multi-core servers, run multiple Node.js instances behind PM2's cluster mode. Socket.IO requires the `@socket.io/cluster-adapter` to work in cluster mode. |
| **Monitor WebSocket Memory** | Each active Socket.IO connection consumes ~5 KB of server memory. For 10,000 concurrent users, expect ~50 MB of WebSocket overhead. |
| **Archive Completed Rides** | Implement an archive job to move completed rides to a separate collection before the 30-day TTL deletes them. This preserves historical data for analytics without growing the primary collection. |

<p align="right"><sub><a href="#table-of-contents">↑ Back to contents</a></sub></p>

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>

## Appendix I: Version History

| Version | Date | Changes |
|---------|------|---------|
| 2.0 | December 2026 | Rewritten for the new app: one page from the opening to Home, a clearer live ride with one button at a time, its own map, a real clock and calendar, and new pictures. |
| 1.0 | July 2026 | Initial release of the comprehensive user manual. Covers all features of Ridify v1.0 including authentication, ride lifecycle, sweep-line algorithm, admin panel, Socket.IO real-time events, REST API reference, security architecture, and legal policies. |

<picture><source media="(prefers-color-scheme: light)" srcset="assets/readme/divider-light.svg"/><img src="assets/readme/divider.svg" width="100%" alt=""/></picture>


<div align="center">

<img src="frontend/assets/icon.png" width="72" alt="Ridify icon"/>

**Ridify User Manual v2.0** · December 2026

Crafted with ❤️ by **Priyanshu Sharan**

[![LinkedIn](https://img.shields.io/badge/LinkedIn-Priyanshu_Sharan-000000?style=for-the-badge&logo=linkedin&logoColor=white&labelColor=1E1E1E)](https://www.linkedin.com/in/priyanshusharan/)
[![README](https://img.shields.io/badge/←_BACK_TO-README-000000?style=for-the-badge&logo=github&logoColor=white&labelColor=1E1E1E)](README.md)

<sub>© 2026 Priyanshu Sharan. All rights reserved. See the [LICENSE](LICENSE) file for details.</sub>

</div>
