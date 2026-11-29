# Scaleverse Studio

**Collect Your Universe.** — Premium Anime Figure, Character Miniature & Collectible E-Commerce Platform.

## Project Structure

This workspace builds directly on the existing Laravel 12 project at the root while organizing the Flutter mobile app and technical documentation cleanly alongside it:

```text
Ryuu-TestProject/          # Laravel 12 REST API Backend (Root)
├── app/                   # Controllers, Models, Middleware, Services
├── database/              # Migrations & Seeders (MySQL)
├── routes/                # api.php (/api/v1/*) & web.php
├── tests/                 # PHPUnit Feature & Unit Tests
├── mobile/                # Flutter (Dart) Customer & Admin App
├── documentation/
│   ├── architecture.md    # System Architecture & RBAC
│   ├── database-schema.md # 14-Table MySQL Schema
│   └── api-endpoints.md   # REST API Specification
└── README.md
```

## Development Phases

- [x] **Phase 0**: Workspace Analysis & Technical Documentation
- [ ] **Phase 1**: Project Setup (Laravel 12 + Sanctum + MySQL + Flutter)
- [ ] **Phase 2**: Authentication & Multi-Admin RBAC
- [ ] **Phase 3**: Customer Dashboard & Catalog
- [ ] **Phase 4**: Shopping Cart, Cart Monitoring & Checkout
- [ ] **Phase 5**: Payment Integration & Verification
- [ ] **Phase 6**: Multi-Admin Dashboard & Activity Logs
- [ ] **Phase 7**: Testing, Security Review & Deployment Prep

## Creating Admin Accounts Safely

Admin accounts (Owner/Super Admin, Admin 2, Admin 3) are **never** hardcoded with default passwords. Create them via CLI:

```bash
php artisan scaleverse:create-admin
```
