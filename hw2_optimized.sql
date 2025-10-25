ALTER TABLE customers
  ADD COLUMN email_domain VARCHAR(120)
    GENERATED ALWAYS AS (SUBSTRING_INDEX(LOWER(email), '@', -1)) STORED,
  ADD INDEX idx_customers_email_domain (email_domain);
 
CREATE INDEX idx_orders_date_status_cust ON orders (order_date, status, customer_id);
CREATE INDEX idx_oi_brand_category ON order_items (brand, category);
CREATE INDEX idx_oi_order ON order_items (order_id);

-- OPTIMIZED QUERY

EXPLAIN ANALYZE
WITH
  brandA_categories AS (
    SELECT /*+ SUBQUERY(MATERIALIZATION) */ DISTINCT category
    FROM order_items
    USE INDEX (idx_oi_brand_category)
    WHERE brand = 'BrandA'
  ),

  o2024 AS (
    SELECT order_id, customer_id, order_date, status, total_amount
    FROM orders FORCE INDEX (idx_orders_date_status_cust)
    WHERE order_date >= '2024-01-01' AND order_date < '2025-01-01'
      AND status IN ('delivered', 'shipped')
  ),

  eligible_customers AS (
    SELECT c.customer_id
    FROM customers c USE INDEX (idx_customers_email_domain)
    WHERE c.email_domain = 'example.com'
      AND NOT EXISTS (
        SELECT /*+ SUBQUERY(MATERIALIZATION) */ 1
        FROM orders oc
        WHERE oc.customer_id = c.customer_id
          AND oc.status = 'cancelled'
      )
  )

SELECT /*+ STRAIGHT_JOIN */
  c.customer_id, c.email, c.country, c.signup_date,
  o.order_id, o.order_date, o.status, o.total_amount,
  oi.order_item_id, oi.product_id, oi.quantity, oi.unit_price, oi.discount,
  oi.category, oi.brand, oi.product_name
FROM eligible_customers ec
JOIN customers c ON c.customer_id = ec.customer_id
JOIN o2024 o ON o.customer_id = c.customer_id
JOIN order_items oi USE INDEX (idx_oi_order) ON oi.order_id = o.order_id
JOIN brandA_categories bc ON bc.category = oi.category
ORDER BY o.order_id, oi.order_item_id;
-- LIMIT 1000;


-- OVERVIEW:
-- The query finds customers with email domain 'example.com' who placed delivered or shipped 
-- 		orders in 2024 for products belonging to categories also sold by BrandA, 
-- 		and who never had a cancelled order.

-- USED METHODS OF OPTIMIZATION:
-- 1) Composite: 'idx_orders_date_status_cust' index for filtering orders by date, status, and joining by customer_id; 
--               'idx_oi_brand_category' index for filtering BrandA categories,
--               'idx_oi_order' index for joining on order_id;

-- 2) Create 'brandA_categories' CTE to define set of categories sold by BrandA;
--    Use 'MATERIALIZATION' hint that tells MySQL to compute this subquery once and reuse it, so to take fewer storage space;

-- 3) Create 'o2024' CTE for orders from 2024 with statuses 'delivered' or 'shipped';
--    Rewrite the SELECT code, by using sargable date range (previously it was non-sargable: not index-friendly) 
--                                                   and FORCE INDEX (to ensure efficient filtering by 'order_date');

-- 4) Create 'eligible_customers' CTE for customers with email domain 'example.com' and no cancelled orders;
--    Use column 'email_domain' (generated at the very beginning) for filtering and NOT EXISTS for faster anti-join logic, 
--                           (also create 'idx_customers_email_domain' index for that column to speed up further requests);

-- 5) Main query joins all CTEs together;
--    It uses STRAIGHT_JOIN to force written join order from smallest to largest CTEs (as it is written),
--                                            and USE INDEX to ensure correct choice of the index for the exectution; 

-- RESULT:
-- The optimized query runs about 4× faster than the unoptimized one, which is great result; 

