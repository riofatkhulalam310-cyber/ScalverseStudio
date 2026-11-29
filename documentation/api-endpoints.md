# Scaleverse Studio — REST API Endpoints

Base URL: `/api/v1`  
Authentication: `Authorization: Bearer <sanctum_token>`  
Response Envelope:
```json
{
  "success": true,
  "message": "Human-readable message",
  "data": {}
}
```

---

## 1. Health & System (Phase 1)

| Method | Endpoint | Auth | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/health` | Public | Service health & version check |

---

## 2. Authentication & Profile (Phase 2)

| Method | Endpoint | Auth | Role | Description |
| :--- | :--- | :--- | :--- | :--- |
| `POST` | `/api/v1/auth/register` | Public | — | Register a new customer account |
| `POST` | `/api/v1/auth/login` | Public | — | Customer/Admin login (returns Sanctum token + role) |
| `POST` | `/api/v1/auth/admin/login` | Public | — | Dedicated Admin login (rejects non-admin roles with 403) |
| `POST` | `/api/v1/auth/forgot-password` | Public | — | Request password reset token |
| `POST` | `/api/v1/auth/reset-password` | Public | — | Reset password with token |
| `GET` | `/api/v1/auth/me` | Sanctum | Any | Get authenticated user profile & role |
| `POST` | `/api/v1/auth/logout` | Sanctum | Any | Revoke current access token |
| `POST` | `/api/v1/auth/logout-all` | Sanctum | Any | Revoke all access tokens for user |

---

## 3. Customer Catalog & Discovery (Phase 3)

| Method | Endpoint | Auth | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/categories` | Public | List active product categories |
| `GET` | `/api/v1/products` | Public | List products (search, category, scale, price range, sort, pagination) |
| `GET` | `/api/v1/products/featured` | Public | Featured collectibles for Home Dashboard |
| `GET` | `/api/v1/products/{slug}` | Public | Full product detail & image gallery |

---

## 4. Customer Shopping, Checkout & Orders (Phase 4 & 5)

| Method | Endpoint | Auth | Role | Description |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/cart` | Sanctum | Customer | Get active cart & items |
| `POST` | `/api/v1/cart/items` | Sanctum | Customer | Add product to cart |
| `PATCH` | `/api/v1/cart/items/{id}` | Sanctum | Customer | Update cart item quantity |
| `DELETE` | `/api/v1/cart/items/{id}` | Sanctum | Customer | Remove cart item |
| `GET` | `/api/v1/addresses` | Sanctum | Customer | List saved shipping addresses |
| `POST` | `/api/v1/addresses` | Sanctum | Customer | Create shipping address |
| `POST` | `/api/v1/checkout` | Sanctum | Customer | Convert active cart into order |
| `GET` | `/api/v1/orders` | Sanctum | Customer | List customer order history |
| `GET` | `/api/v1/orders/{orderNumber}` | Sanctum | Customer | Order detail & shipment tracking |
| `POST` | `/api/v1/payments/{orderNumber}` | Sanctum | Customer | Initiate / submit payment |
| `POST` | `/api/v1/payments/webhook` | Public (Signed) | — | Payment gateway verification callback |
| `GET` | `/api/v1/complaints` | Sanctum | Customer | List customer complaints |
| `POST` | `/api/v1/complaints` | Sanctum | Customer | Submit new complaint |

---

## 5. Multi-Admin Dashboard & Operations (Phase 6)

All `/api/v1/admin/*` endpoints require `auth:sanctum` and `role:super_admin,admin`.  
Customer tokens receive `403 Forbidden`.

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET` | `/api/v1/admin/dashboard` | KPIs, recent orders, low stock, customer activity, sales chart |
| `GET` | `/api/v1/admin/carts` | Real-time/periodic customer cart monitoring (read-only) |
| `GET` | `/api/v1/admin/orders` | All orders with payment & shipment filters |
| `PATCH` | `/api/v1/admin/orders/{id}/status` | Update order status (logged to `admin_activity_logs`) |
| `PATCH` | `/api/v1/admin/orders/{id}/shipment` | Update courier & tracking number (logged) |
| `GET` | `/api/v1/admin/products` | List all products (including inactive) |
| `POST` | `/api/v1/admin/products` | Create product (logged) |
| `PUT` | `/api/v1/admin/products/{id}` | Update product & stock (logged) |
| `DELETE` | `/api/v1/admin/products/{id}` | Archive/delete product (logged) |
| `GET` | `/api/v1/admin/customers` | List customers & order summaries |
| `GET` | `/api/v1/admin/complaints` | List & filter customer complaints |
| `PATCH` | `/api/v1/admin/complaints/{id}` | Respond/update complaint status (logged) |
| `GET` | `/api/v1/admin/activity-logs` | Paginated admin audit trail |
| `POST` | `/api/v1/admin/admins` | Super Admin only: create/manage Admin 2 & Admin 3 |
