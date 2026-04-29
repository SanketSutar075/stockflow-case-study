-- ============================================================
-- TABLE: companies
-- Each company is a tenant on the StockFlow SaaS platform.
-- ============================================================
CREATE TABLE companies (
    id         SERIAL       PRIMARY KEY,
    name       VARCHAR(255) NOT NULL,
    email      VARCHAR(255) NOT NULL UNIQUE,
    created_at TIMESTAMP    NOT NULL DEFAULT NOW()
);
 
 
-- ============================================================
-- TABLE: warehouses
-- A company can have many warehouses.
-- ============================================================
CREATE TABLE warehouses (
    id         SERIAL       PRIMARY KEY,
    company_id INT          NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    name       VARCHAR(255) NOT NULL,
    address    TEXT,
    is_active  BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP    NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_warehouses_company ON warehouses(company_id);
 
 
-- ============================================================
-- TABLE: suppliers
-- Global supplier catalogue shared across companies.
-- ============================================================
CREATE TABLE suppliers (
    id            SERIAL       PRIMARY KEY,
    name          VARCHAR(255) NOT NULL,
    contact_email VARCHAR(255),
    contact_phone VARCHAR(50),
    address       TEXT,
    created_at    TIMESTAMP    NOT NULL DEFAULT NOW()
);
 
 
-- ============================================================
-- TABLE: company_suppliers  (junction)
-- Tracks which suppliers a company works with.
-- ============================================================
CREATE TABLE company_suppliers (
    company_id  INT NOT NULL REFERENCES companies(id)  ON DELETE CASCADE,
    supplier_id INT NOT NULL REFERENCES suppliers(id)  ON DELETE CASCADE,
    PRIMARY KEY (company_id, supplier_id)
);
 
 
-- ============================================================
-- TABLE: products
-- Product catalogue, scoped per company (multi-tenant).
-- ============================================================
CREATE TABLE products (
    id                  SERIAL       PRIMARY KEY,
    company_id          INT          NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    supplier_id         INT          REFERENCES suppliers(id) ON DELETE SET NULL,
    name                VARCHAR(255) NOT NULL,
    sku                 VARCHAR(100) NOT NULL,
    description         TEXT,
    price               DECIMAL(12,2) NOT NULL CHECK (price >= 0),
    low_stock_threshold INT          NOT NULL DEFAULT 10,
    product_type        VARCHAR(20)  NOT NULL DEFAULT 'standard',
    -- product_type IN ('standard', 'bundle')
    is_active           BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at          TIMESTAMP    NOT NULL DEFAULT NOW(),
    UNIQUE (company_id, sku)   -- SKU unique per company (not globally)
);
CREATE INDEX idx_products_company ON products(company_id);
CREATE INDEX idx_products_sku     ON products(company_id, sku);
 
 
-- ============================================================
-- TABLE: bundle_items  (self-referencing many-to-many)
-- Defines which products make up a "bundle" product.
-- ============================================================
CREATE TABLE bundle_items (
    bundle_product_id    INT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    component_product_id INT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
    -- RESTRICT prevents deleting a component that is used in a bundle
    quantity             INT NOT NULL DEFAULT 1 CHECK (quantity > 0),
    PRIMARY KEY (bundle_product_id, component_product_id)
);
 
 
-- ============================================================
-- TABLE: inventory
-- Stock level per product per warehouse (many-to-many bridge).
-- ============================================================
CREATE TABLE inventory (
    id           SERIAL PRIMARY KEY,
    product_id   INT    NOT NULL REFERENCES products(id)   ON DELETE CASCADE,
    warehouse_id INT    NOT NULL REFERENCES warehouses(id) ON DELETE CASCADE,
    quantity     INT    NOT NULL DEFAULT 0 CHECK (quantity >= 0),
    reserved_qty INT    NOT NULL DEFAULT 0,
    -- reserved_qty = stock locked for pending orders
    -- available stock = quantity - reserved_qty
    updated_at   TIMESTAMP NOT NULL DEFAULT NOW(),
    UNIQUE (product_id, warehouse_id)
);
CREATE INDEX idx_inventory_product   ON inventory(product_id);
CREATE INDEX idx_inventory_warehouse ON inventory(warehouse_id);
 
 
-- ============================================================
-- TABLE: inventory_transactions
-- Immutable audit log of every stock movement.
-- Powers trend analysis and days_until_stockout calculation.
-- ============================================================
CREATE TABLE inventory_transactions (
    id               SERIAL      PRIMARY KEY,
    inventory_id     INT         NOT NULL REFERENCES inventory(id),
    transaction_type VARCHAR(20) NOT NULL,
    -- Values: 'sale' | 'purchase' | 'adjustment' | 'return'
    quantity_change  INT         NOT NULL,  -- positive=in, negative=out
    quantity_before  INT         NOT NULL,
    quantity_after   INT         NOT NULL,
    reference_id     INT,                   -- FK to order or purchase_order
    note             TEXT,
    created_by       INT,                   -- user_id
    created_at       TIMESTAMP   NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_inv_tx_inventory ON inventory_transactions(inventory_id);
CREATE INDEX idx_inv_tx_created   ON inventory_transactions(created_at);
