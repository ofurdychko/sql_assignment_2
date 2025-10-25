EXPLAIN ANALYZE
SELECT
  c.customer_id, c.email, c.country, c.signup_date,
  o.order_id, o.order_date, o.status, o.total_amount,
  oi.order_item_id, oi.product_id, oi.quantity, oi.unit_price, oi.discount,
  oi.category, oi.brand, oi.product_name
FROM customers c
LEFT JOIN orders o
  ON o.customer_id = c.customer_id
LEFT JOIN order_items oi
  ON oi.order_id = o.order_id
WHERE
  YEAR(o.order_date) = 2024
  AND (o.status = 'delivered' OR o.status = 'shipped')
  AND UPPER(c.email) LIKE '%@EXAMPLE.COM'
  AND oi.category IN (
    SELECT DISTINCT oi2.category
    FROM order_items oi2
    WHERE oi2.brand = 'BrandA'
  )
  AND c.customer_id NOT IN (
    SELECT customer_id
    FROM orders
    WHERE status = 'cancelled'
  )
ORDER BY o.order_id, oi.order_item_id;
-- LIMIT 1000;