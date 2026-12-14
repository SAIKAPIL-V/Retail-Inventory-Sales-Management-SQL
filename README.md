# Retail Inventory and Sales Management System

A normalized retail database project for MySQL 8.0. Inventory is derived from
recorded purchase and sale line items: purchase triggers add received units,
and sale triggers deduct sold units while preventing stock from going negative.
Sale processing is transactional and captures the product's current selling
price on each sale line.

## Requirements

- MySQL Community Server 8.0 (InnoDB, JSON_TABLE, CHECK constraints)
- A MySQL client such as `mysql`

## Setup

Run these scripts in order from this directory. The schema script creates and
selects the `retail_inventory` database. The sample scripts are intended for a
fresh database; they are not seed-data migrations and should not be run twice
without clearing the database first.

```sh
mysql -u root -p < database_schema.sql
mysql -u root -p < triggers.sql
mysql -u root -p < sample_data.sql
mysql -u root -p < views.sql
mysql -u root -p < stored_procedures.sql
```

Then run the query examples as needed:

```sh
mysql -u root -p < crud_operations.sql
mysql -u root -p < joins_and_aggregations.sql
mysql -u root -p < reports.sql
```

`views.sql`, `triggers.sql`, and `stored_procedures.sql` can be re-run to
replace their corresponding database objects. The CRUD demonstration cleans
up its own temporary product and customer.

## Database structure

| Table | Purpose |
| --- | --- |
| `categories` | Unique product categories |
| `suppliers` | Supplier contact and address details |
| `customers` | Customer contact details |
| `products` | SKU, category, supplier, selling price, available stock, reorder level |
| `purchases` | Supplier purchase headers and references |
| `purchase_items` | Product quantities and costs received on each purchase |
| `sales` | Sale headers, customer, timestamp, and status |
| `sale_items` | Products, quantities, and sale-time unit prices |

Primary/foreign keys preserve referential integrity; unique constraints protect
category names, supplier names/emails, customer emails, product SKUs, purchase
references, and repeated product lines per document. Monetary values use
`DECIMAL`; stock and quantities use unsigned integers with positive-quantity
checks. Foreign-key and report indexes support common joins, date filters, and
inventory lookups.

## Features

- `crud_operations.sql`: inserts, selects with `WHERE`/`ORDER BY`, updates,
  deletes, `GROUP BY`/`HAVING`, and `COMMIT`/`ROLLBACK` examples.
- `joins_and_aggregations.sql`: inner, left, and right joins; multi-table
  joins; `SUM`, `COUNT`, `AVG`, `MIN`, and `MAX`.
- `views.sql`: `vw_sales_summary` and `vw_inventory_report`.
- `stored_procedures.sql`: `sp_process_sale` accepts a JSON array of product
  IDs and quantities; it validates lines, captures current prices, writes
  sale data in a transaction, and rolls back on SQL errors.
- `triggers.sql`: purchase lines add stock; sale lines deduct stock. Sale line
  insert/update/delete and purchase line insert/update/delete maintain stock.
  Voiding a completed sale restores its stock; a voided sale cannot be
  reopened. Insufficient stock and invalid quantities raise SQL errors.
- `reports.sql`: monthly revenue, top-selling products, available stock,
  low-stock/reorder list, and supplier purchase totals.

The database stores unit price on each sale line so past revenue does not
change when a product's current price is updated. Sales totals are calculated
from their line items rather than redundantly stored in the sale header.
Purchase and sale headers cannot be deleted while line items remain; delete
individual lines first so the stock-maintenance triggers can run.

## Example procedure call

Find the product ID with `SELECT product_id, sku FROM products`, then call:

```sql
CALL sp_process_sale(
    1,
    JSON_ARRAY(
        JSON_OBJECT('product_id', 2, 'quantity', 1),
        JSON_OBJECT('product_id', 6, 'quantity', 2)
    ),
    @new_sale_id
);
SELECT @new_sale_id AS created_sale_id;
```

For quick invocation in a client:

```sh
mysql -u root -p retail_inventory
```

## Sample outputs

With the included seed data, `reports.sql` produces these representative
results (currency is in the same unspecified currency as the configured
prices):

**Monthly revenue**

| sales_month | completed_sales | units_sold | monthly_revenue |
| --- | ---: | ---: | ---: |
| 2026-03 | 3 | 17 | 1933.50 |
| 2026-04 | 1 | 4 | 1036.50 |

**Top-selling products (first rows)**

| sku | product_name | units_sold | revenue |
| --- | --- | ---: | ---: |
| MOU-2001 | Ergo Wireless Mouse | 7 | 175.00 |
| USB-2003 | 128GB USB-C Flash Drive | 6 | 75.00 |
| KEY-2002 | Mechanical Office Keyboard | 3 | 135.00 |

**Low-stock products**

| sku | stock_quantity | reorder_level |
| --- | ---: | ---: |
| MON-3001 | 24 | 25 |
| MOU-2001 | 93 | 95 |
| USB-2003 | 114 | 120 |

These are illustrative expected query results from the included rows, not
hardcoded values in the SQL: every report computes its output from current
database records.

## Validation notes

The scripts target MySQL 8.0 and use genuine DDL, DML, views, stored routines,
triggers, constraints, and report queries. Run the setup order above on a
MySQL 8.0 server to execute the complete integration workflow. The SQL files
are kept separate so each feature can also be inspected and run independently
after its prerequisites are installed.
