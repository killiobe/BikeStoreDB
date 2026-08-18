# BikeStores teaching database

`BikeStore_Database.sqlite` is the canonical database for SQL instruction and the Week 6 project. Course materials should link to this file instead of distributing additional copies.

## Open in a browser

[Open BikeStores in Datasette Lite](https://lite.datasette.io/?url=https%3A%2F%2Fgithub.com%2Fkilliobe%2FBikeStoreDB%2Fblob%2Fmain%2FBikeStore_Database.sqlite)

Datasette Lite runs the database in the browser and provides a read-only SQL editor, so no SQLite installation is required.

## What was standardized

- Dates use ISO 8601 text (`YYYY-MM-DD`). This is SQLite's recommended sortable text representation.
- `order_statuses` translates the numeric status codes used by `orders`.
- Every entity has a primary key, and relationships are declared with foreign keys. SQLite write clients must enable them with `PRAGMA foreign_keys = ON;`; the supplied schema does this automatically.
- `stocks` has a `snapshot_date` so students cannot accidentally treat current inventory as historical inventory.
- Three synthetic product-cost scenarios support estimated gross-margin analysis without presenting invented values as historical accounting records.
- `dataset_metadata` records important interpretation and provenance notes inside the database.
- Frequently joined and filtered columns are indexed.

The source data did not include an inventory snapshot date. For instruction, `2024-06-01`—the latest shipment date in the data—is used as the snapshot anchor. This is an explicit assumption, not an observed source value.

## Important analytical rules

- Status 4 (`Completed`) represents fulfilled orders. Use it for realized-sales analysis unless a question explicitly asks about pipeline or rejected orders.
- Net sales after discount is `quantity * list_price * (1 - discount)`.
- The source data does not include observed product cost. `product_costs` supplies explicitly synthetic low-, base-, and high-cost planning scenarios.
- Estimated COGS is `quantity * product_costs.unit_cost`.
- Estimated gross profit is net sales after discount minus estimated COGS.
- Estimated gross margin is estimated gross profit divided by net sales after discount.
- Always identify the cost scenario and label results **estimated** or **scenario-based**. These measures are not operating profit or net income and exclude labor, freight, returns, overhead, taxes, and other expenses.
- Inventory is a single snapshot. It supports questions about current assortment and inventory alignment, but not historical stockouts, inventory turns, or inventory levels at the time of a sale.

## Core relationships

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    ORDER_STATUSES ||--o{ ORDERS : classifies
    STORES ||--o{ ORDERS : receives
    STAFFS ||--o{ ORDERS : handles
    STORES ||--o{ STAFFS : employs
    STAFFS o|--o{ STAFFS : manages
    ORDERS ||--|{ ORDER_ITEMS : contains
    PRODUCTS ||--o{ ORDER_ITEMS : appears_in
    BRANDS ||--o{ PRODUCTS : makes
    CATEGORIES ||--o{ PRODUCTS : groups
    CATEGORIES ||--|| CATEGORY_COST_ASSUMPTIONS : parameterizes
    PRODUCTS ||--o{ PRODUCT_COSTS : assigned
    COST_SCENARIOS ||--o{ PRODUCT_COSTS : varies
    STORES ||--o{ STOCKS : holds
    PRODUCTS ||--o{ STOCKS : stocked_as
```

## Data dictionary

| Table | Grain | Primary key |
|---|---|---|
| `brands` | One product brand | `brand_id` |
| `categories` | One product category | `category_id` |
| `category_cost_assumptions` | One synthetic base-cost ratio per category | `category_id` |
| `cost_scenarios` | One instructional purchasing-cost scenario | `scenario_id` |
| `customers` | One customer | `customer_id` |
| `dataset_metadata` | One interpretation/provenance note | `metadata_key` |
| `orders` | One customer order | `order_id` |
| `order_items` | One line item within an order | `order_id`, `item_id` |
| `order_statuses` | One order-status code | `order_status` |
| `products` | One product/model | `product_id` |
| `product_costs` | One synthetic unit-cost assumption per product and scenario | `product_id`, `scenario_id` |
| `staffs` | One employee | `staff_id` |
| `stocks` | One product at one store on the documented snapshot date | `store_id`, `product_id` |
| `stores` | One retail store | `store_id` |

## Synthetic cost methodology

The cost model is designed for learning, not for making claims about the bicycle industry. Each category has a faculty-designed base cost ratio. `product_costs` applies that ratio to the product's reference list price and then applies one of three scenario multipliers:

| Category | Base assumed cost as % of reference list price |
|---|---:|
| Children Bicycles | 58% |
| Comfort Bicycles | 60% |
| Cruisers Bicycles | 62% |
| Cyclocross Bicycles | 66% |
| Electric Bikes | 72% |
| Mountain Bikes | 65% |
| Road Bikes | 68% |

These percentages were deliberately selected as case parameters. They are not empirical estimates or industry benchmarks.

| Scenario | Multiplier | Interpretation |
|---|---:|---|
| `low_cost` | 0.90 | Favorable purchasing conditions: 10% below base assumed costs |
| `base_cost` | 1.00 | Base instructional planning assumption |
| `high_cost` | 1.12 | Cost pressure: 12% above base assumed costs |

The scenarios are intended for sensitivity analysis. A strong conclusion remains useful across scenarios; a recommendation that reverses under another scenario should be described as assumption-sensitive.

`BikeStore_Schema.sql` contains the canonical schema, lookup values, constraints, indexes, and metadata definitions. `Synthetic_Cost_Model.sql` documents and reproducibly generates the cost assumptions after core product data is loaded. Legacy database versions and the older SQL dump are intentionally excluded from this repository so students encounter only the canonical version.
