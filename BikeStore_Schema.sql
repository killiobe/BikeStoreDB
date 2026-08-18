PRAGMA foreign_keys = ON;

CREATE TABLE dataset_metadata (
    metadata_key TEXT PRIMARY KEY,
    metadata_value TEXT NOT NULL,
    notes TEXT
);

CREATE TABLE order_statuses (
    order_status INTEGER PRIMARY KEY,
    status_name TEXT NOT NULL UNIQUE,
    status_description TEXT NOT NULL
);

CREATE TABLE brands (
    brand_id INTEGER PRIMARY KEY,
    brand_name TEXT NOT NULL UNIQUE
);

CREATE TABLE categories (
    category_id INTEGER PRIMARY KEY,
    category_name TEXT NOT NULL UNIQUE
);

CREATE TABLE customers (
    customer_id INTEGER PRIMARY KEY,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    phone TEXT,
    email TEXT NOT NULL,
    street TEXT,
    city TEXT,
    state TEXT,
    zip_code TEXT
);

CREATE TABLE stores (
    store_id INTEGER PRIMARY KEY,
    store_name TEXT NOT NULL UNIQUE,
    phone TEXT,
    email TEXT,
    street TEXT,
    city TEXT,
    state TEXT,
    zip_code TEXT
);

CREATE TABLE staffs (
    staff_id INTEGER PRIMARY KEY,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE,
    phone TEXT,
    active INTEGER NOT NULL CHECK (active IN (0, 1)),
    store_id INTEGER NOT NULL,
    manager_id INTEGER,
    FOREIGN KEY (store_id) REFERENCES stores(store_id),
    FOREIGN KEY (manager_id) REFERENCES staffs(staff_id)
        DEFERRABLE INITIALLY DEFERRED
);

CREATE TABLE products (
    product_id INTEGER PRIMARY KEY,
    product_name TEXT NOT NULL,
    brand_id INTEGER NOT NULL,
    category_id INTEGER NOT NULL,
    model_year INTEGER NOT NULL CHECK (model_year BETWEEN 1900 AND 2100),
    list_price REAL NOT NULL CHECK (list_price >= 0),
    FOREIGN KEY (brand_id) REFERENCES brands(brand_id),
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
);

CREATE TABLE cost_scenarios (
    scenario_id INTEGER PRIMARY KEY,
    scenario_code TEXT NOT NULL UNIQUE,
    scenario_name TEXT NOT NULL UNIQUE,
    cost_multiplier REAL NOT NULL CHECK (cost_multiplier > 0),
    scenario_description TEXT NOT NULL
);

CREATE TABLE category_cost_assumptions (
    category_id INTEGER PRIMARY KEY,
    base_cost_ratio REAL NOT NULL CHECK (base_cost_ratio > 0 AND base_cost_ratio < 1),
    assumption_note TEXT NOT NULL,
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
);

CREATE TABLE product_costs (
    product_id INTEGER NOT NULL,
    scenario_id INTEGER NOT NULL,
    reference_list_price REAL NOT NULL CHECK (reference_list_price >= 0),
    assumed_cost_ratio REAL NOT NULL CHECK (assumed_cost_ratio > 0),
    unit_cost REAL NOT NULL CHECK (unit_cost >= 0),
    is_synthetic INTEGER NOT NULL DEFAULT 1 CHECK (is_synthetic = 1),
    methodology_version TEXT NOT NULL,
    PRIMARY KEY (product_id, scenario_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id),
    FOREIGN KEY (scenario_id) REFERENCES cost_scenarios(scenario_id)
);

CREATE TABLE orders (
    order_id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL,
    order_status INTEGER NOT NULL,
    order_date TEXT NOT NULL CHECK (date(order_date) = order_date),
    required_date TEXT CHECK (required_date IS NULL OR date(required_date) = required_date),
    shipped_date TEXT CHECK (shipped_date IS NULL OR date(shipped_date) = shipped_date),
    store_id INTEGER NOT NULL,
    staff_id INTEGER NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (order_status) REFERENCES order_statuses(order_status),
    FOREIGN KEY (store_id) REFERENCES stores(store_id),
    FOREIGN KEY (staff_id) REFERENCES staffs(staff_id)
);

CREATE TABLE order_items (
    order_id INTEGER NOT NULL,
    item_id INTEGER NOT NULL,
    product_id INTEGER NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    list_price REAL NOT NULL CHECK (list_price >= 0),
    discount REAL NOT NULL CHECK (discount BETWEEN 0 AND 1),
    PRIMARY KEY (order_id, item_id),
    FOREIGN KEY (order_id) REFERENCES orders(order_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE TABLE stocks (
    store_id INTEGER NOT NULL,
    product_id INTEGER NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity >= 0),
    snapshot_date TEXT NOT NULL CHECK (date(snapshot_date) = snapshot_date),
    PRIMARY KEY (store_id, product_id),
    FOREIGN KEY (store_id) REFERENCES stores(store_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE INDEX idx_staffs_store_id ON staffs(store_id);
CREATE INDEX idx_staffs_manager_id ON staffs(manager_id);
CREATE INDEX idx_products_brand_id ON products(brand_id);
CREATE INDEX idx_products_category_id ON products(category_id);
CREATE INDEX idx_orders_customer_id ON orders(customer_id);
CREATE INDEX idx_orders_order_status ON orders(order_status);
CREATE INDEX idx_orders_order_date ON orders(order_date);
CREATE INDEX idx_orders_store_id ON orders(store_id);
CREATE INDEX idx_orders_staff_id ON orders(staff_id);
CREATE INDEX idx_order_items_product_id ON order_items(product_id);
CREATE INDEX idx_stocks_product_id ON stocks(product_id);
CREATE INDEX idx_product_costs_scenario_id ON product_costs(scenario_id);

INSERT INTO order_statuses VALUES
    (1, 'Pending', 'Order received but not yet processed.'),
    (2, 'Processing', 'Order is being prepared for fulfillment.'),
    (3, 'Rejected', 'Order was rejected or cancelled and should not be counted as a completed sale.'),
    (4, 'Completed', 'Order was fulfilled and should be counted as a completed sale.');

INSERT INTO cost_scenarios VALUES
    (1, 'low_cost', 'Low-cost scenario', 0.90, 'Synthetic favorable purchasing scenario: costs are 10% below the base instructional assumptions.'),
    (2, 'base_cost', 'Base-cost scenario', 1.00, 'Synthetic planning scenario based on faculty-designed category cost ratios.'),
    (3, 'high_cost', 'High-cost scenario', 1.12, 'Synthetic cost-pressure scenario: costs are 12% above the base instructional assumptions.');

INSERT INTO dataset_metadata VALUES
    ('dataset_version', '2026.1', 'Course-ready rebuild created 2026-08-14.'),
    ('date_format', 'YYYY-MM-DD', 'ISO 8601 text dates sort and filter chronologically in SQLite.'),
    ('inventory_snapshot_date', '2024-06-01', 'Instructional assumption. The source did not provide a snapshot date, so the latest shipment date in the dataset is used as the anchor.'),
    ('inventory_interpretation', 'current snapshot', 'Stocks are one point-in-time observation, not inventory history. Do not infer stockouts or historical inventory levels.'),
    ('product_cost', 'synthetic scenarios available', 'The source contains no observed costs. product_costs contains faculty-designed instructional assumptions, not historical accounting data.'),
    ('cost_methodology_version', '2026.1', 'See Synthetic_Cost_Model.sql and the database README. Results must be labeled estimated or scenario-based.'),
    ('sales_measure', 'quantity * list_price * (1 - discount)', 'Call this net sales after discount, not profit. Restrict realized-sales analysis to Completed orders unless the question requires otherwise.');
