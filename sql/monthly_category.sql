SELECT COALESCE(p.product_category_name, 'other')     AS product_category_name,
       date_trunc('month', o.order_purchase_timestamp) AS month,
       COUNT(*)                                        AS units,
       SUM(i.price)                                    AS revenue
FROM items i
JOIN orders o        ON i.order_id   = o.order_id
LEFT JOIN products p ON i.product_id = p.product_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= ?
  AND o.order_purchase_timestamp <  ?
GROUP BY 1, 2
ORDER BY 1, 2;