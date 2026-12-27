# Ridify privacy policy

_Last updated: 27 December 2026_

This policy covers Ridify, an app for sharing rides, with a server that stores accounts and rides. It says what is collected, why, where it goes and how to delete it.

[Terms and conditions](TERMS_AND_CONDITIONS.md) · [User manual](../USER_MANUAL.md) · [Back to the README](../README.md)

## At a glance

|  |  |
|---|---|
| **Account** | Needed. Verified by email. |
| **Location** | Shared with the people in your ride, once it has started |
| **ID document** | Only if you ask to be verified as a driver |
| **Sold or used for ads** | Never |

## Contents

1. [Who this covers](#1-who-this-covers)
2. [What is handled, and why](#2-what-is-handled-and-why)
3. [Services that receive data](#3-services-that-receive-data)
4. [Cookies and tracking](#4-cookies-and-tracking)
5. [Who sees what](#5-who-sees-what)
6. [How to delete your data](#6-how-to-delete-your-data)
7. [Your rights](#7-your-rights)
8. [Security](#8-security)
9. [Children](#9-children)
10. [If you run your own copy](#10-if-you-run-your-own-copy)
11. [Changes to this policy](#11-changes-to-this-policy)
12. [Contact](#12-contact)

---

## 1. Who this covers

Ridify is made by Priyanshu Sharan. It is a free project, not a company. “You” means anyone who uses it.

## 2. What is handled, and why

| What | Why | Where, and for how long |
|---|---|---|
| Name, age and email | To create your account and show who is in the car | The database, until you delete your account |
| Password | To sign you in | The database, only as a bcrypt hash |
| One-time codes | To check your email | The database, hashed, for 10 minutes |
| Pickup, destination, route, seats, fare and payment status | To match, run and split the ride | The database, for 30 days after the last change |
| Live position of the driver | To show the car on the map | Passed on during the ride |
| Chat messages | So that people in a ride can talk | With the ride, for 30 days after the last change |
| Photo of an ID document | To verify a driver | Google Drive. It isn’t deleted automatically. |
| Verification and ban status | To keep people safe | The database |
| IP address | To stop abuse | The server’s memory and the host’s logs |

Nothing else is collected on purpose. Data is never sold, and never used for advertising.

## 3. Services that receive data

| Service | What it does and receives | Its policy |
|---|---|---|
| Render | Hosts the online version. Render receives your IP address and request details. | [Read it](https://render.com/privacy) |
| MongoDB | Stores the database | [Read it](https://www.mongodb.com/legal/privacy/privacy-policy) |
| EmailJS | Receives your email address to deliver codes | [Read it](https://www.emailjs.com/legal/privacy-policy/) |
| Google Apps Script and Drive | Stores ID documents | [Read it](https://policies.google.com/privacy) |
| OpenFreeMap | Sends the road data for the map. It receives your IP address and the map area you look at. | [Read it](https://openfreemap.org/privacy/) |
| Open-Meteo | Sends the weather. It receives your IP address and the place the weather is for. | [Read it](https://open-meteo.com/en/terms) |
| OpenStreetMap: map tiles and Nominatim | Receives your IP address, the map area you look at and the places you search for | [Read it](https://osmfoundation.org/wiki/Privacy_Policy) |
| OSRM | Receives the start and end of a route | [Read it](https://project-osrm.org/) |

These companies follow their own policies and may process data in other countries. Ridify doesn’t control how long they keep their logs.

## 4. Cookies and tracking

There are no advertising cookies, no analytics and no trackers. The app keeps your sign-in tokens on your device.

## 5. Who sees what

**People in your ride** see your name, verification status, email, pickup, drop-off, fare and messages. **Administrators** can see accounts, rides and ID documents. **Other users** see the rides that are on offer, including the driver’s name. Your live position isn’t shared before a ride starts.

## 6. How to delete your data

- Choose **Profile → Delete Account**. This removes your account and cancels your active rides.
- Finished rides disappear by themselves after 30 days.
- Deleting your account doesn’t remove an ID photo from Google Drive. Ask an administrator to delete it.
- You can turn off location, camera and notifications in your device’s settings. Some features then stop working.

## 7. Your rights

Depending on where you live, you can ask to see, correct, receive or delete your personal data, to limit its use, or to complain to a data protection authority. In India these rights come from the Digital Personal Data Protection Act, 2023, and in the European Union from the GDPR. Most of them you can use yourself, in the app.

## 8. Security

Reasonable care is taken, such as encrypted connections to the hosted version and as little stored data as possible. No system is perfectly safe. If you find a weakness, please report it privately before you tell others.

## 9. Children

Ridify is for adults. It isn’t meant for anyone under 18.

## 10. If you run your own copy

Whoever runs a copy of Ridify is responsible for the data in it. This policy describes the original version, not copies run or changed by others.

## 11. Changes to this policy

When Ridify starts to handle data differently, this page changes and gets a new date. Earlier versions stay in the [history of this file](https://github.com/priyanshusharan-cmd/ridify/commits/main/docs/PRIVACY_POLICY.md).

## 12. Contact

Open an issue at [github.com/priyanshusharan-cmd/ridify/issues](https://github.com/priyanshusharan-cmd/ridify/issues). Issues are public, so don’t include private information. For anything private, such as deleting an ID document, message Priyanshu Sharan on [LinkedIn](https://www.linkedin.com/in/priyanshusharan/).
