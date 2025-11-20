**FLEXA – Flex Your Time. Flex Your Talent.**

A student-centered service marketplace built with Flutter & Firebase.


**⭐ Overview**

FLEXA is a mobile platform designed to connect students with service providers within the university community. Students can offer or request services such as tutoring, photography, delivery, housekeeping, laptop repair, and more.

The app includes role-based access, service listings, booking management, payment verification, ratings, service provider dashboards, and an admin panel.

This project was developed as my Final Year Project (FYP) using Flutter, Firebase, and MVVM architecture.


**🔧 Tech Stack**

Flutter (Dart) – UI and mobile logic

Firebase Authentication – user sign-in and registration

Cloud Firestore – database for services, bookings, users, payments

Firebase Storage – for service provider certifications

MVVM Architecture – clean separation of logic and UI

Provider / ChangeNotifier – state management


**📌 Key Features**

👤 User Roles

Customer

Service Provider

Admin

📱 Customer Features

Browse services by category

View service details, packages, and available time slots

Book services

Upload payment receipts

View booking status and payment verification

🛠 Service Provider Features

Add and manage services

Add customizable service packages

Set operation hours

Manage bookings and availability

Upload certifications

View revenue breakdown (earnings, platform fees, withdrawable amount)

Profile management (rating, phone, address, bank details)

🛡 Admin Features

Manage service categories

Review user disputes / feedback

Verify transactions

Approve withdrawals

Generate booking and user analytics


**🧱 Architecture**

FLEXA follows MVVM (Model–View–ViewModel):

Model → Entities for Service, Booking, Package, User, Payment

View → Flutter UI pages

ViewModel → Handles business logic, Firebase operations, and state updates

Firebase → Acts as backend for all CRUD and authentication

**📂 Project Structure**

lib/

 ├── models/

 ├── views/
 
 ├── viewmodels/
 
 ├── services/
 
 ├── widgets/
 
 ├── utils/


**🗃 Database (Firestore)**

Collections include:

users

serviceprov

services

packages

bookings

payments

certificates

service_category

ratings

All IDs follow readable custom prefixes like SV00001, PK001, BK00001, PM00001.


**👩🏻‍💻 My Contributions**

Designed full system architecture

Developed entire mobile app (90% coding)

Built MVVM structure

Implemented booking system & payment workflow

Created Admin Dashboard

Built Firestore structure & data rules

Integrated Firebase Authentication, Firestore & Storage

Designed UI and reusable widgets

Documentation for FYP report


**📬 Contact**

Nizkia Musawir 

📧 nzkya03@gmail.com

🔗 linkedin.com/in/nizkiamusawir

🔗 https://linktr.ee/NizkiaMusawir
