SELECT 
    order_id,
    customer_id,
    order_status,
    TO_TIMESTAMP(order_purchase_timestamp, 'YYYY-MM-DD HH24:MI:SS') AS order_purchase_timestamp,
    TO_TIMESTAMP(order_approved_at, 'YYYY-MM-DD HH24:MI:SS') AS order_approved_at,
    TO_TIMESTAMP(order_delivered_carrier_date, 'YYYY-MM-DD HH24:MI:SS') AS order_delivered_carrier_date,
    TO_TIMESTAMP(order_delivered_customer_date, 'YYYY-MM-DD HH24:MI:SS') AS order_delivered_customer_date,
    TO_TIMESTAMP(order_estimated_delivery_date, 'YYYY-MM-DD HH24:MI:SS') AS order_estimated_delivery_date
FROM {{ source('olist_bronze', 'orders_raw') }}
WHERE order_id IS NOT NULL
AND customer_id IS NOT NULL