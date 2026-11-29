# Scaleverse Studio — Database Schema

Database Engine: **MySQL 8.x** (with SQLite `:memory:` support for automated PHPUnit tests).  
All tables use `BIGINT UNSIGNED` auto-increment primary keys, `timestamps` (`created_at`, `updated_at`), appropriate foreign keys, and indexes on frequently queried columns.

---

## 1. Entity Relationship Overview

- `roles` 1 ─── * `users`
- `users` 1 ─── * `addresses`
- `users` 1 ─── * `carts`
- `users` 1 ─── * `orders`
- `users` 1 ─── * `complaints`
- `users` (admin) 1 ─── * `admin_activity_logs`
- `categories` 1 ─── * `products`
- `products` 1 ─── * `product_images`
- `carts` 1 ─── * `cart_items` * ─── 1 `products`
- `orders` 1 ─── * `order_items` * ─── 1 `products`
- `orders` 1 ─── 1 `payments`
- `orders` 1 ─── 1 `shipments`

---

## 2. Table Definitions

### 2.1 `roles`
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | PK, AI | |
| `name` | `VARCHAR(50)` | UNIQUE, NOT NULL | `super_admin`, `admin`, `customer` |
| `display_name` | `VARCHAR(100)` | NOT NULL | e.g. Owner / Super Admin, Admin, Customer |
| `description` | `VARCHAR(255)` | NULL | |
| `created_at` / `updated_at` | `TIMESTAMP` | NULL | |

### 2.2 `users`
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | PK, AI | |
| `role_id` | `BIGINT UNSIGNED` | FK → `roles.id`, INDEX | |
| `name` | `VARCHAR(255)` | NOT NULL | |
| `email` | `VARCHAR(255)` | UNIQUE, NOT NULL | |
| `phone` | `VARCHAR(30)` | NULL, INDEX | |
| `avatar_url` | `VARCHAR(500)` | NULL | |
| `is_active` | `BOOLEAN` | DEFAULT `true`, INDEX | Allows suspending accounts |
| `email_verified_at` | `TIMESTAMP` | NULL | |
| `password` | `VARCHAR(255)` | NOT NULL | Hashed via bcrypt/argon2 |
| `remember_token` | `VARCHAR(100)` | NULL | |
| `created_at` / `updated_at` | `TIMESTAMP` | NULL | |

### 2.3 `categories`
| Column | Type | Constraints |
| :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | PK, AI |
| `name` | `VARCHAR(120)` | NOT NULL |
| `slug` | `VARCHAR(140)` | UNIQUE, NOT NULL |
| `description` | `TEXT` | NULL |
| `image_url` | `VARCHAR(500)` | NULL |
| `is_active` | `BOOLEAN` | DEFAULT `true` |
| `created_at` / `updated_at` | `TIMESTAMP` | NULL |

### 2.4 `products`
| Column | Type | Constraints |
| :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | PK, AI |
| `category_id` | `BIGINT UNSIGNED` | FK → `categories.id`, INDEX |
| `name` | `VARCHAR(255)` | NOT NULL, INDEX |
| `slug` | `VARCHAR(255)` | UNIQUE, NOT NULL |
| `sku` | `VARCHAR(80)` | UNIQUE, NOT NULL |
| `series` | `VARCHAR(150)` | NULL (Anime title / franchise) |
| `manufacturer` | `VARCHAR(150)` | NULL (e.g. Good Smile, Bandai, Kotobukiya) |
| `scale` | `VARCHAR(50)` | NULL (e.g. 1/7, 1/8, Nendoroid, Non-scale) |
| `description` | `TEXT` | NULL |
| `price` | `DECIMAL(14,2)` | NOT NULL |
| `stock` | `INT UNSIGNED` | DEFAULT `0`, INDEX |
| `low_stock_threshold` | `INT UNSIGNED` | DEFAULT `5` |
| `is_featured` | `BOOLEAN` | DEFAULT `false`, INDEX |
| `is_active` | `BOOLEAN` | DEFAULT `true`, INDEX |
| `created_at` / `updated_at` | `TIMESTAMP` | NULL |

### 2.5 `product_images`
| Column | Type | Constraints |
| :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | PK, AI |
| `product_id` | `BIGINT UNSIGNED` | FK → `products.id` ON DELETE CASCADE, INDEX |
| `image_url` | `VARCHAR(500)` | NOT NULL |
| `is_primary` | `BOOLEAN` | DEFAULT `false` |
| `sort_order` | `INT UNSIGNED` | DEFAULT `0` |
| `created_at` / `updated_at` | `TIMESTAMP` | NULL |

### 2.6 `carts`
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | PK, AI | |
| `user_id` | `BIGINT UNSIGNED` | FK → `users.id` ON DELETE CASCADE, INDEX | |
| `status` | `ENUM('active','abandoned','checkout_completed')` | DEFAULT `'active'`, INDEX | For Admin Cart Monitoring |
| `last_activity_at` | `TIMESTAMP` | NULL, INDEX | |
| `created_at` / `updated_at` | `TIMESTAMP` | NULL | |

### 2.7 `cart_items`
| Column | Type | Constraints |
| :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | PK, AI |
| `cart_id` | `BIGINT UNSIGNED` | FK → `carts.id` ON DELETE CASCADE, INDEX |
| `product_id` | `BIGINT UNSIGNED` | FK → `products.id` ON DELETE CASCADE, INDEX |
| `quantity` | `INT UNSIGNED` | NOT NULL |
| `unit_price` | `DECIMAL(14,2)` | NOT NULL |
| `created_at` / `updated_at` | `TIMESTAMP` | NULL |

### 2.8 `addresses`
| Column | Type | Constraints |
| :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | PK, AI |
| `user_id` | `BIGINT UNSIGNED` | FK → `users.id` ON DELETE CASCADE, INDEX |
| `label` | `VARCHAR(60)` | NOT NULL (Home, Office, etc.) |
| `recipient_name` | `VARCHAR(150)` | NOT NULL |
| `phone` | `VARCHAR(30)` | NOT NULL |
| `street_address` | `TEXT` | NOT NULL |
| `city` | `VARCHAR(100)` | NOT NULL |
| `province` | `VARCHAR(100)` | NOT NULL |
| `postal_code` | `VARCHAR(20)` | NOT NULL |
| `is_default` | `BOOLEAN` | DEFAULT `false` |
| `created_at` / `updated_at` | `TIMESTAMP` | NULL |

### 2.9 `orders`
| Column | Type | Constraints |
| :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | PK, AI |
| `user_id` | `BIGINT UNSIGNED` | FK → `users.id`, INDEX |
| `address_id` | `BIGINT UNSIGNED` | FK → `addresses.id` |
| `order_number` | `VARCHAR(50)` | UNIQUE, NOT NULL |
| `status` | `ENUM('pending','paid','processing','shipped','completed','cancelled')` | DEFAULT `'pending'`, INDEX |
| `subtotal` | `DECIMAL(14,2)` | NOT NULL |
| `shipping_cost` | `DECIMAL(14,2)` | DEFAULT `0` |
| `total_amount` | `DECIMAL(14,2)` | NOT NULL |
| `notes` | `TEXT` | NULL |
| `created_at` / `updated_at` | `TIMESTAMP` | NULL |

### 2.10 `order_items`
| Column | Type | Constraints |
| :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | PK, AI |
| `order_id` | `BIGINT UNSIGNED` | FK → `orders.id` ON DELETE CASCADE, INDEX |
| `product_id` | `BIGINT UNSIGNED` | FK → `products.id` |
| `product_name` | `VARCHAR(255)` | NOT NULL (snapshot) |
| `quantity` | `INT UNSIGNED` | NOT NULL |
| `unit_price` | `DECIMAL(14,2)` | NOT NULL |
| `subtotal` | `DECIMAL(14,2)` | NOT NULL |
| `created_at` / `updated_at` | `TIMESTAMP` | NULL |

### 2.11 `payments`
| Column | Type | Constraints |
| :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | PK, AI |
| `order_id` | `BIGINT UNSIGNED` | FK → `orders.id` ON DELETE CASCADE, UNIQUE |
| `payment_method` | `VARCHAR(60)` | NOT NULL |
| `payment_status` | `ENUM('unpaid','pending','paid','failed','refunded')` | DEFAULT `'unpaid'`, INDEX |
| `transaction_reference` | `VARCHAR(150)` | NULL, INDEX |
| `amount` | `DECIMAL(14,2)` | NOT NULL |
| `paid_at` | `TIMESTAMP` | NULL |
| `created_at` / `updated_at` | `TIMESTAMP` | NULL |

### 2.12 `shipments`
| Column | Type | Constraints |
| :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | PK, AI |
| `order_id` | `BIGINT UNSIGNED` | FK → `orders.id` ON DELETE CASCADE, UNIQUE |
| `courier` | `VARCHAR(80)` | NULL |
| `tracking_number` | `VARCHAR(120)` | NULL, INDEX |
| `shipping_status` | `ENUM('preparing','shipped','in_transit','delivered')` | DEFAULT `'preparing'`, INDEX |
| `shipped_at` | `TIMESTAMP` | NULL |
| `delivered_at` | `TIMESTAMP` | NULL |
| `created_at` / `updated_at` | `TIMESTAMP` | NULL |

### 2.13 `complaints`
| Column | Type | Constraints |
| :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | PK, AI |
| `user_id` | `BIGINT UNSIGNED` | FK → `users.id` ON DELETE CASCADE, INDEX |
| `order_id` | `BIGINT UNSIGNED` | FK → `orders.id` ON DELETE SET NULL, NULL |
| `subject` | `VARCHAR(200)` | NOT NULL |
| `message` | `TEXT` | NOT NULL |
| `status` | `ENUM('open','in_progress','resolved','closed')` | DEFAULT `'open'`, INDEX |
| `admin_reply` | `TEXT` | NULL |
| `handled_by` | `BIGINT UNSIGNED` | FK → `users.id` ON DELETE SET NULL, NULL |
| `created_at` / `updated_at` | `TIMESTAMP` | NULL |

### 2.14 `admin_activity_logs`
| Column | Type | Constraints |
| :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | PK, AI |
| `admin_id` | `BIGINT UNSIGNED` | FK → `users.id`, INDEX |
| `action` | `VARCHAR(100)` | NOT NULL, INDEX |
| `target_type` | `VARCHAR(100)` | NOT NULL |
| `target_id` | `BIGINT UNSIGNED` | NULL, INDEX |
| `description` | `TEXT` | NOT NULL |
| `old_values` | `JSON` | NULL |
| `new_values` | `JSON` | NULL |
| `ip_address` | `VARCHAR(45)` | NULL |
| `created_at` / `updated_at` | `TIMESTAMP` | NULL |
