SELECT 
    order_id,
    CAST(order_item_id AS INT) AS order_item_id,
    product_id,
    seller_id,
    TO_TIMESTAMP(shipping_limit_date, 'YYYY-MM-DD HH24:MI:SS') AS shipping_limit_date,
    CAST(price AS FLOAT) AS price,
    CAST(freight_value AS FLOAT) AS freight_value
FROM {{ source('olist_bronze', 'order_items_raw') }}
WHERE order_id IS NOT NULL
AND product_id IS NOT NULL
AND seller_id IS NOT NULL