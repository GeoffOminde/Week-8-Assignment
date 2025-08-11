# Home Linen Inventory & Orders (MySQL)

A relational database for managing products, variants (size/color), categories, materials, suppliers and purchase orders, customers and addresses, orders with items, payments, shipments, and per-location inventory.

## How to run / import

1. Ensure MySQL 8.0.16+ is installed.
2. Create a database (optional):
   ```sql
   CREATE DATABASE home_linen_db DEFAULT CHARACTER SET utf8mb4 DEFAULT COLLATE utf8mb4_unicode_ci;
   USE home_linen_db;