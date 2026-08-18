-- BikeStores synthetic instructional cost model, version 2026.1
-- Run against the canonical database after the core product data has been loaded.
-- These values are faculty-designed scenario assumptions, not observed costs or
-- industry benchmarks.

PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS cost_scenarios (
    scenario_id INTEGER PRIMARY KEY,
    scenario_code TEXT NOT NULL UNIQUE,
    scenario_name TEXT NOT NULL UNIQUE,
    cost_multiplier REAL NOT NULL CHECK (cost_multiplier > 0),
    scenario_description TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS category_cost_assumptions (
    category_id INTEGER PRIMARY KEY,
    base_cost_ratio REAL NOT NULL CHECK (base_cost_ratio > 0 AND base_cost_ratio < 1),
    assumption_note TEXT NOT NULL,
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
);

CREATE TABLE IF NOT EXISTS product_costs (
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

CREATE INDEX IF NOT EXISTS idx_product_costs_scenario_id
    ON product_costs(scenario_id);

BEGIN;

INSERT OR REPLACE INTO cost_scenarios VALUES
    (1, 'low_cost', 'Low-cost scenario', 0.90, 'Synthetic favorable purchasing scenario: costs are 10% below the base instructional assumptions.'),
    (2, 'base_cost', 'Base-cost scenario', 1.00, 'Synthetic planning scenario based on faculty-designed category cost ratios.'),
    (3, 'high_cost', 'High-cost scenario', 1.12, 'Synthetic cost-pressure scenario: costs are 12% above the base instructional assumptions.');

DELETE FROM product_costs;
DELETE FROM category_cost_assumptions;

INSERT INTO category_cost_assumptions (category_id, base_cost_ratio, assumption_note)
SELECT category_id,
       CASE category_name
           WHEN 'Children Bicycles'   THEN 0.58
           WHEN 'Comfort Bicycles'    THEN 0.60
           WHEN 'Cruisers Bicycles'   THEN 0.62
           WHEN 'Cyclocross Bicycles' THEN 0.66
           WHEN 'Electric Bikes'      THEN 0.72
           WHEN 'Mountain Bikes'      THEN 0.65
           WHEN 'Road Bikes'          THEN 0.68
       END,
       'Faculty-designed instructional ratio selected to create meaningful category and scenario comparisons; not an observed or industry-estimated cost.'
FROM categories;

INSERT INTO product_costs (
    product_id,
    scenario_id,
    reference_list_price,
    assumed_cost_ratio,
    unit_cost,
    is_synthetic,
    methodology_version
)
SELECT p.product_id,
       s.scenario_id,
       ROUND(p.list_price, 2),
       ROUND(a.base_cost_ratio * s.cost_multiplier, 4),
       ROUND(p.list_price * a.base_cost_ratio * s.cost_multiplier, 2),
       1,
       '2026.1'
FROM products AS p
JOIN category_cost_assumptions AS a USING (category_id)
CROSS JOIN cost_scenarios AS s;

INSERT OR REPLACE INTO dataset_metadata VALUES
    ('product_cost', 'synthetic scenarios available', 'The source contains no observed costs. product_costs contains faculty-designed instructional assumptions, not historical accounting data.'),
    ('cost_methodology_version', '2026.1', 'Costs use products.list_price as a reference, category base-cost ratios, and scenario multipliers. Results must be labeled estimated or scenario-based.');

COMMIT;
