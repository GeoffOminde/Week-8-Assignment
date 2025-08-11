/* ============================================================
   Home Linen Inventory & Orders — MySQL Relational Schema
   Author: Your Name
   Purpose: End-to-end schema for products, variants, inventory,
            purchasing, sales orders, payments, and shipping.

   Notes:
   - Demonstrates 1-1, 1-M, M-M, and a self-referencing hierarchy.
   - Uses InnoDB, utf8mb4, and CHECK constraints (MySQL 8.0.16+).
   - Only CREATE TABLE statements (plus optional DB selection).
   ============================================================ */

/* Optional: create and select a dedicated database */
-- CREATE DATABASE IF NOT EXISTS home_linen_db
--   DEFAULT CHARACTER SET utf8mb4
--   DEFAULT COLLATE utf8mb4_unicode_ci;
-- USE home_linen_db;

/* Enforce safer defaults for integrity */
SET NAMES utf8mb4;
SET time_zone = '+00:00';
SET sql_mode = 'STRICT_ALL_TABLES';

/* ============================================================
   Reference tables (lookup dimensions)
   ============================================================ */

/* Sizes (e.g., Twin, Full, Queen, King) */
CREATE TABLE sizes (
  size_id       BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name          VARCHAR(50)     NOT NULL,
  code          VARCHAR(20)     NOT NULL,
  created_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (size_id),
  UNIQUE KEY uq_sizes_name (name),
  UNIQUE KEY uq_sizes_code (code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* Colors with optional hex code */
CREATE TABLE colors (
  color_id      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name          VARCHAR(50)     NOT NULL,
  hex_code      CHAR(7)         DEFAULT NULL,  -- e.g., #AABBCC
  created_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (color_id),
  UNIQUE KEY uq_colors_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* Materials (e.g., Cotton, Linen, Bamboo) */
CREATE TABLE materials (
  material_id   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name          VARCHAR(100)    NOT NULL,
  created_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (material_id),
  UNIQUE KEY uq_materials_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* Categories with self-referencing parent_id (recursive hierarchy) */
CREATE TABLE categories (
  category_id   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name          VARCHAR(100)    NOT NULL,
  parent_id     BIGINT UNSIGNED DEFAULT NULL,
  created_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (category_id),
  UNIQUE KEY uq_categories_name_parent (name, parent_id),
  KEY idx_categories_parent (parent_id),
  CONSTRAINT fk_categories_parent
    FOREIGN KEY (parent_id) REFERENCES categories(category_id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* ============================================================
   Core product catalog
   ============================================================ */

/* Products (style-level) */
CREATE TABLE products (
  product_id    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name          VARCHAR(150)    NOT NULL,
  slug          VARCHAR(160)    NOT NULL,       -- URL-friendly unique identifier
  brand         VARCHAR(100)    DEFAULT NULL,
  description   TEXT            DEFAULT NULL,
  active        TINYINT(1)      NOT NULL DEFAULT 1,
  created_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (product_id),
  UNIQUE KEY uq_products_slug (slug)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* Many-to-Many: products ↔ categories */
CREATE TABLE product_categories (
  product_id    BIGINT UNSIGNED NOT NULL,
  category_id   BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (product_id, category_id),
  KEY idx_prodcat_category (category_id),
  CONSTRAINT fk_prodcat_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_prodcat_category
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* Many-to-Many: products ↔ materials */
CREATE TABLE product_materials (
  product_id    BIGINT UNSIGNED NOT NULL,
  material_id   BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (product_id, material_id),
  KEY idx_prodmat_material (material_id),
  CONSTRAINT fk_prodmat_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_prodmat_material
    FOREIGN KEY (material_id) REFERENCES materials(material_id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* Product variants (SKU-level) — 1:M from products */
CREATE TABLE variants (
  variant_id    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  product_id    BIGINT UNSIGNED NOT NULL,
  size_id       BIGINT UNSIGNED NOT NULL,
  color_id      BIGINT UNSIGNED NOT NULL,
  sku           VARCHAR(64)     NOT NULL,
  barcode       VARCHAR(64)     DEFAULT NULL,
  price         DECIMAL(10,2)   NOT NULL,
  cost          DECIMAL(10,2)   DEFAULT NULL,
  status        VARCHAR(20)     NOT NULL DEFAULT 'active',
  created_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (variant_id),
  UNIQUE KEY uq_variants_sku (sku),
  UNIQUE KEY uq_variants_combo (product_id, size_id, color_id),
  KEY idx_variants_product (product_id),
  KEY idx_variants_size (size_id),
  KEY idx_variants_color (color_id),
  CONSTRAINT fk_variants_product
    FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_variants_size
    FOREIGN KEY (size_id) REFERENCES sizes(size_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_variants_color
    FOREIGN KEY (color_id) REFERENCES colors(color_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_variants_price CHECK (price >= 0),
  CONSTRAINT ck_variants_cost CHECK (cost IS NULL OR cost >= 0),
  CONSTRAINT ck_variants_status CHECK (status IN ('active','inactive','discontinued'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* ============================================================
   Inventory and locations
   ============================================================ */

/* Stock locations (e.g., Warehouse Nakuru, Shop Front) */
CREATE TABLE inventory_locations (
  location_id   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name          VARCHAR(120)    NOT NULL,
  code          VARCHAR(40)     NOT NULL,
  created_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (location_id),
  UNIQUE KEY uq_locations_name (name),
  UNIQUE KEY uq_locations_code (code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* Inventory per variant per location (composite PK) */
CREATE TABLE inventory (
  variant_id         BIGINT UNSIGNED NOT NULL,
  location_id        BIGINT UNSIGNED NOT NULL,
  quantity_on_hand   INT UNSIGNED    NOT NULL DEFAULT 0,
  quantity_reserved  INT UNSIGNED    NOT NULL DEFAULT 0,
  updated_at         TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (variant_id, location_id),
  KEY idx_inventory_location (location_id),
  CONSTRAINT fk_inventory_variant
    FOREIGN KEY (variant_id) REFERENCES variants(variant_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_inventory_location
    FOREIGN KEY (location_id) REFERENCES inventory_locations(location_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_inventory_nonneg CHECK (quantity_on_hand >= 0 AND quantity_reserved >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* ============================================================
   Suppliers and purchasing
   ============================================================ */

CREATE TABLE suppliers (
  supplier_id   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name          VARCHAR(150)    NOT NULL,
  email         VARCHAR(150)    DEFAULT NULL,
  phone         VARCHAR(40)     DEFAULT NULL,
  created_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (supplier_id),
  UNIQUE KEY uq_suppliers_name (name),
  UNIQUE KEY uq_suppliers_email (email),
  UNIQUE KEY uq_suppliers_phone (phone)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* Purchase orders (header) */
CREATE TABLE purchase_orders (
  po_id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  supplier_id   BIGINT UNSIGNED NOT NULL,
  ordered_at    DATETIME        NOT NULL,
  expected_at   DATETIME        DEFAULT NULL,
  status        VARCHAR(20)     NOT NULL DEFAULT 'draft',
  notes         TEXT            DEFAULT NULL,
  PRIMARY KEY (po_id),
  KEY idx_po_supplier (supplier_id),
  CONSTRAINT fk_po_supplier
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_po_status CHECK (status IN ('draft','submitted','received','cancelled'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* Purchase order items (detail) */
CREATE TABLE purchase_order_items (
  po_id         BIGINT UNSIGNED NOT NULL,
  variant_id    BIGINT UNSIGNED NOT NULL,
  quantity      INT UNSIGNED    NOT NULL,
  unit_cost     DECIMAL(10,2)   NOT NULL,
  PRIMARY KEY (po_id, variant_id),
  KEY idx_poi_variant (variant_id),
  CONSTRAINT fk_poi_po
    FOREIGN KEY (po_id) REFERENCES purchase_orders(po_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_poi_variant
    FOREIGN KEY (variant_id) REFERENCES variants(variant_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_poi_qty CHECK (quantity > 0),
  CONSTRAINT ck_poi_cost CHECK (unit_cost >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* ============================================================
   Customers, addresses, and orders
   ============================================================ */

CREATE TABLE customers (
  customer_id   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  first_name    VARCHAR(100)    NOT NULL,
  last_name     VARCHAR(100)    NOT NULL,
  email         VARCHAR(150)    NOT NULL,
  phone         VARCHAR(40)     DEFAULT NULL,
  created_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (customer_id),
  UNIQUE KEY uq_customers_email (email),
  UNIQUE KEY uq_customers_phone (phone)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* 1-to-1: each customer has at most one profile row */
CREATE TABLE customer_profiles (
  customer_id   BIGINT UNSIGNED NOT NULL,
  gender        VARCHAR(20)     DEFAULT NULL,
  date_of_birth DATE            DEFAULT NULL,
  marketing_opt_in TINYINT(1)   NOT NULL DEFAULT 0,
  PRIMARY KEY (customer_id),
  CONSTRAINT fk_cprofile_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT ck_cprofile_gender CHECK (gender IN ('male','female','nonbinary','prefer_not_to_say') OR gender IS NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* Addresses (1-M from customers; can be used by orders) */
CREATE TABLE addresses (
  address_id    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  customer_id   BIGINT UNSIGNED NOT NULL,
  label         VARCHAR(60)     NOT NULL,   -- e.g., 'Home', 'Office'
  line1         VARCHAR(160)    NOT NULL,
  line2         VARCHAR(160)    DEFAULT NULL,
  city          VARCHAR(100)    NOT NULL,
  region        VARCHAR(100)    DEFAULT NULL,  -- County/State
  postal_code   VARCHAR(20)     DEFAULT NULL,
  country       VARCHAR(100)    NOT NULL DEFAULT 'Kenya',
  created_at    TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (address_id),
  KEY idx_addresses_customer (customer_id),
  CONSTRAINT fk_addresses_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  UNIQUE KEY uq_address_label_per_customer (customer_id, label)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* Orders (header) */
CREATE TABLE orders (
  order_id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  customer_id       BIGINT UNSIGNED NOT NULL,
  shipping_address_id BIGINT UNSIGNED DEFAULT NULL,
  billing_address_id  BIGINT UNSIGNED DEFAULT NULL,
  placed_at         DATETIME        NOT NULL,
  status            VARCHAR(20)     NOT NULL DEFAULT 'pending',
  payment_status    VARCHAR(20)     NOT NULL DEFAULT 'unpaid',
  total_amount      DECIMAL(12,2)   NOT NULL DEFAULT 0.00,
  notes             TEXT            DEFAULT NULL,
  PRIMARY KEY (order_id),
  KEY idx_orders_customer (customer_id),
  KEY idx_orders_status (status),
  CONSTRAINT fk_orders_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_orders_ship_address
    FOREIGN KEY (shipping_address_id) REFERENCES addresses(address_id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_orders_bill_address
    FOREIGN KEY (billing_address_id) REFERENCES addresses(address_id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT ck_orders_status CHECK (status IN ('pending','confirmed','fulfilled','cancelled','returned')),
  CONSTRAINT ck_orders_payment CHECK (payment_status IN ('unpaid','paid','refunded','partial')),
  CONSTRAINT ck_orders_total CHECK (total_amount >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* 1-to-1: a single payment record per order (unique FK == PK) */
CREATE TABLE order_payments (
  order_id       BIGINT UNSIGNED NOT NULL,
  method         VARCHAR(40)     NOT NULL,   -- e.g., 'mpesa','card','cash'
  paid_at        DATETIME        DEFAULT NULL,
  amount         DECIMAL(12,2)   NOT NULL,
  reference_code VARCHAR(100)    DEFAULT NULL, -- e.g., M-Pesa receipt
  PRIMARY KEY (order_id),
  CONSTRAINT fk_opayment_order
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT ck_opayment_amount CHECK (amount >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* Order items (detail) — composite PK; 1-M from orders, M-1 to variants */
CREATE TABLE order_items (
  order_id     BIGINT UNSIGNED NOT NULL,
  variant_id   BIGINT UNSIGNED NOT NULL,
  quantity     INT UNSIGNED    NOT NULL,
  unit_price   DECIMAL(10,2)   NOT NULL,
  discount     DECIMAL(10,2)   NOT NULL DEFAULT 0.00,
  PRIMARY KEY (order_id, variant_id),
  KEY idx_oit_variant (variant_id),
  CONSTRAINT fk_oit_order
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_oit_variant
    FOREIGN KEY (variant_id) REFERENCES variants(variant_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_oit_qty CHECK (quantity > 0),
  CONSTRAINT ck_oit_price CHECK (unit_price >= 0),
  CONSTRAINT ck_oit_discount CHECK (discount >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/* Shipments (an order can have multiple shipments) */
CREATE TABLE shipments (
  shipment_id   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  order_id      BIGINT UNSIGNED NOT NULL,
  shipped_at    DATETIME        DEFAULT NULL,
  carrier       VARCHAR(80)     DEFAULT NULL,
  tracking_no   VARCHAR(120)    DEFAULT NULL,
  status        VARCHAR(20)     NOT NULL DEFAULT 'pending',
  PRIMARY KEY (shipment_id),
  KEY idx_shipments_order (order_id),
  UNIQUE KEY uq_shipments_tracking (tracking_no),
  CONSTRAINT fk_shipments_order
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT ck_shipments_status CHECK (status IN ('pending','in_transit','delivered','lost','returned'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;