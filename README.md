# 🏠 Home Linen Inventory & Orders — MySQL Schema

This project provides a **complete MySQL relational database schema** for managing a **home linen business**.  
It covers **products, variants, inventory, purchasing, customers, orders, payments, and shipping**, while demonstrating relational best practices.

---

## 📑 Features

- ✅ **Product Catalog**: Products, variants (size, color), categories, and materials  
- ✅ **Inventory Management**: Stock levels tracked across multiple locations  
- ✅ **Purchasing**: Suppliers, purchase orders, and purchase items  
- ✅ **Customer Management**: Profiles, addresses, and contact info  
- ✅ **Sales & Orders**: Orders with items, payments, and shipments  
- ✅ **Relational Modeling**:  
  - 1:1 — Customers ↔ Profiles, Orders ↔ Payments  
  - 1:M — Products ↔ Variants, Customers ↔ Orders  
  - M:N — Products ↔ Categories, Products ↔ Materials  
  - Recursive hierarchy — Categories (parent-child)

---

## 🛠️ Tech Details

- **Database**: MySQL 8.0+ (uses `CHECK` constraints)  
- **Engine**: InnoDB (transactional, supports foreign keys)  
- **Charset**: `utf8mb4` (full Unicode support)  
- **Constraints**: Primary keys, unique keys, foreign keys, check constraints  
- **Integrity Rules**: Cascading deletes/updates, safe defaults  

---

## 📂 Schema Overview

### Reference Tables
- `sizes` — e.g., Twin, Full, Queen, King  
- `colors` — e.g., Blue, White, with optional hex code  
- `materials` — e.g., Cotton, Linen, Bamboo  
- `categories` — hierarchical product categories  

### Product Catalog
- `products` — style-level definition  
- `product_categories` — many-to-many bridge  
- `product_materials` — many-to-many bridge  
- `variants` — SKU-level, tied to size & color  

### Inventory
- `inventory_locations` — e.g., warehouses, shops  
- `inventory` — stock levels per variant per location  

### Suppliers & Purchasing
- `suppliers` — vendor info  
- `purchase_orders` — PO headers  
- `purchase_order_items` — PO details (variants, qty, cost)  

### Customers & Orders
- `customers` — core info  
- `customer_profiles` — optional 1:1 profile  
- `addresses` — multiple addresses per customer  
- `orders` — order header  
- `order_items` — order lines (variants, qty, price)  
- `order_payments` — 1:1 payment per order  
- `shipments` — multiple shipments per order  

---

## ⚙️ Setup

1. Clone or copy the SQL schema file.  
2. Connect to MySQL 8.0+ with a privileged user.  
3. Run the schema:

   ```bash
   mysql -u root -p < schema.sql
   ```
4. Use the new database:

```sql
USE home_linen_db;
```
## 🚀 Example Queries
List all products and their variants:

```sql
SELECT p.name AS product, v.sku, s.name AS size, c.name AS color, v.price
FROM products p
JOIN variants v ON p.product_id = v.product_id
JOIN sizes s ON v.size_id = s.size_id
JOIN colors c ON v.color_id = c.color_id;
```
Check stock levels across locations:

```sql
SELECT v.sku, l.name AS location, i.quantity_on_hand
FROM inventory i
JOIN variants v ON i.variant_id = v.variant_id
JOIN inventory_locations l ON i.location_id = l.location_id;
```
Get customer orders with payments:

```sql
SELECT o.order_id, o.placed_at, o.status, op.amount, op.method
FROM orders o
LEFT JOIN order_payments op ON o.order_id = op.order_id
WHERE o.customer_id = 1;
```
## 📖 Notes
Designed for Kenya as default country but supports global expansion.

Uses CHECK constraints (requires MySQL 8.0.16+).

Foreign keys enforce referential integrity.

Schema can be extended with triggers, stored procedures, or reporting views.

## 👤 Author
Your Name
📧 your.email@example.com
🔗 GitHub Profile

## 📜 License
This project is released under the MIT License.
You’re free to use, modify, and distribute with attribution.