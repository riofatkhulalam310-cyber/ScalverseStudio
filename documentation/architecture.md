# Scaleverse Studio — System Architecture

> **Tagline:** Collect Your Universe.  
> **Domain:** Premium Anime Figure, Character Miniature, Collectible & Merchandise E-Commerce Platform

---

## 1. High-Level Architecture

Scaleverse Studio uses a decoupled **Client–Server REST API** architecture:

```
┌──────────────────────────────────────────────────────────┐
│                 Flutter Mobile & Web App                 │
│     (Material 3 + Dark Midnight UI + Coral Neon Theme)   │
│  ┌─────────────────────────┐  ┌───────────────────────┐  │
│  │   Customer Module       │  │  Multi-Admin Module   │  │
│  │   (15 Screens)          │  │  (Dashboard, Cart,    │  │
│  │                         │  │   Orders, Logs, etc.) │  │
│  └────────────┬────────────┘  └──────────┬────────────┘  │
└───────────────┼──────────────────────────┼───────────────┘
                │   HTTPS / REST JSON + Bearer Token (Sanctum)
                ▼
┌──────────────────────────────────────────────────────────┐
│                Laravel 12 REST API Backend               │
│  ┌──────────────┐  ┌──────────────┐  ┌────────────────┐  │
│  │ Sanctum Auth │  │ RBAC Middle- │  │ Activity Log   │  │
│  │ & Token Mgmt │  │ ware & Guard │  │ Service        │  │
│  └──────┬───────┘  └──────┬───────┘  └───────┬────────┘  │
│         └─────────────────┼──────────────────┘           │
│                           ▼                              │
│  ┌────────────────────────────────────────────────────┐  │
│  │      Domain Controllers, FormRequests, Models      │  │
│  └────────────────────────┬───────────────────────────┘  │
└───────────────────────────┼──────────────────────────────┘
                            ▼
┌──────────────────────────────────────────────────────────┐
│                      MySQL Database                      │
│   14+ Normalized Tables with Foreign Keys & Indexing     │
└──────────────────────────────────────────────────────────┘
```

---

## 2. Brand & UI/UX Design System

| Token | Hex | Usage |
| :--- | :--- | :--- |
| Background | `#040506` | Primary scaffold & viewport background |
| Surface | `#101216` | Cards, bottom sheets, modals, input fields |
| Primary Accent | `#FF6363` | Coral Neon — primary CTA buttons, active states, highlights |
| Secondary Accent | `#009999` | Teal Neon — badges, secondary actions, status indicators |
| Text Primary | `#F5F5F5` | Headings, primary body text |
| Text Secondary | `#A0A0A0` | Subtitles, metadata, placeholders |

---

## 3. User Roles & Access Control (RBAC)

Scaleverse Studio enforces strict backend Role-Based Access Control via `roles` table and Laravel middleware (`role:customer`, `role:super_admin,admin`):

1. **Customer (`customer`)**:
   - Self-registration, login, logout, forgot/reset password.
   - Browse catalog, search & filter, view product details.
   - Manage personal cart, addresses, checkout, payment, order history, order tracking, complaints, and WhatsApp CS.
   - Strictly blocked (`403 Forbidden`) from all `/api/v1/admin/*` endpoints.

2. **Owner / Super Admin (`super_admin`)**:
   - Full administrative access, including managing admin accounts (Admin 2, Admin 3), viewing all customers, monitoring carts, managing products/stock, orders, payments, complaints, sales reports, and audit logs.

3. **Admin (`admin`)** — e.g., Admin 2 & Admin 3:
   - Personal individual accounts (no shared credentials, no hardcoded default passwords in source code).
   - Access to Multi-Admin Dashboard, customer data, real-time/periodic cart monitoring (read-only), order & payment monitoring, product/stock management, complaint handling, and sales reports.
   - Every critical mutation is recorded in `admin_activity_logs` with `admin_id`, `action`, `model_type`, `model_id`, `old_values`, `new_values`, and timestamp.

---

## 4. Folder Structure

### Workspace Root (Laravel 12 Backend API + Documentation + Mobile)

```text
Ryuu-TestProject/                  # Scaleverse Studio Workspace Root
├── app/
│   ├── Http/
│   │   ├── Controllers/Api/V1/
│   │   │   ├── Auth/              # AuthController, PasswordResetController
│   │   │   ├── Customer/          # Catalog, Cart, Checkout, Order, Payment, Profile, Complaint
│   │   │   └── Admin/             # Dashboard, Product, Order, CartMonitor, Customer, ActivityLog
│   │   ├── Middleware/            # EnsureUserHasRole
│   │   ├── Requests/              # FormRequest validation classes
│   │   └── Resources/             # API JSON Resources
│   ├── Models/                    # Eloquent Models (User, Role, Product, Cart, Order, etc.)
│   └── Services/                  # ActivityLogger, CartService, OrderService, PaymentService
├── config/                        # Laravel & Sanctum config
├── database/
│   ├── migrations/                # Versioned schema migrations
│   └── seeders/                   # RoleSeeder & environment-driven AdminSeeder
├── routes/
│   ├── api.php                    # /api/v1/* REST routes
│   └── web.php                    # Health / landing route
├── tests/
│   └── Feature/Api/V1/            # Automated PHPUnit feature tests
├── mobile/                        # Flutter Application
│   ├── lib/
│   │   ├── core/
│   │   │   ├── config/            # API base URL, WhatsApp CS config
│   │   │   ├── network/           # HTTP client, Sanctum token interceptor
│   │   │   ├── storage/           # Secure token & session storage
│   │   │   └── theme/             # Dark Midnight & Coral Neon ThemeData
│   │   ├── data/
│   │   │   ├── models/            # User, Role, Product, Cart, Order, etc.
│   │   │   └── repositories/      # AuthRepository, ProductRepository, etc.
│   │   ├── presentation/
│   │   │   ├── providers/         # AuthProvider & state management
│   │   │   ├── screens/
│   │   │   │   ├── auth/          # Splash, Onboarding, Login, Register, ForgotPassword
│   │   │   │   ├── customer/      # Home, Catalog, Detail, Cart, Checkout, Payment, Orders, Tracking, Profile, Support
│   │   │   │   └── admin/         # AdminDashboard, CartMonitoring, OrderMonitoring, Products, ActivityLogs
│   │   │   └── widgets/           # FloatingWhatsAppButton, NeonButton, ProductCard, etc.
│   │   └── main.dart
│   └── pubspec.yaml
├── documentation/
│   ├── architecture.md
│   ├── database-schema.md
│   └── api-endpoints.md
└── README.md
```

---

## 5. Security Architecture

- **Authentication**: Laravel Sanctum personal access tokens (`Authorization: Bearer <token>`).
- **Password Hashing**: Bcrypt/Argon2 via Laravel `Hash::make()` and `hashed` model cast.
- **No Hardcoded Admin Passwords**: Admin accounts are provisioned via artisan command (`php artisan scaleverse:create-admin`) or `.env`-configured seeders, never hardcoded in source files.
- **Input Validation**: Dedicated `FormRequest` classes on all mutating endpoints.
- **Authorization**: `EnsureUserHasRole` middleware + policy/ownership checks so customers can only access their own resources and cannot access admin routes.
- **WhatsApp Customer Support**: Floating action button on Product Detail, Order/Tracking, and Customer Support screens opening `https://wa.me/6285198257690?text=...`.
