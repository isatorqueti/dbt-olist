WITH pagamentos AS (
    SELECT
        order_id,
        SUM(payment_value) AS valor_total_pago,
        MAX(payment_installments) AS max_parcelas,
        STRING_AGG(DISTINCT payment_type, ', ') AS formas_pagamento
    FROM {{ ref('silver_payments') }}
    GROUP BY order_id
),

itens AS (
    SELECT
        order_id,
        COUNT(DISTINCT order_item_id) AS qtd_itens,
        SUM(price) AS valor_produtos,
        SUM(freight_value) AS valor_frete,
        MIN(product_id) AS product_id,
        MIN(seller_id) AS seller_id
    FROM {{ ref('silver_order_items') }}
    GROUP BY order_id
)

SELECT
    o.order_id,
    c.customer_id,
    i.product_id,
    TO_CHAR(o.order_purchase_timestamp, 'YYYYMMDD') AS date_id,
    i.qtd_itens,
    i.valor_produtos,
    i.valor_frete,
    i.valor_produtos + i.valor_frete AS valor_total_itens,
    p.valor_total_pago,
    p.max_parcelas,
    p.formas_pagamento,
    r.review_score,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    EXTRACT(DAY FROM (o.order_delivered_customer_date - o.order_purchase_timestamp)) AS dias_para_entrega,
    CASE
        WHEN o.order_delivered_customer_date <= o.order_estimated_delivery_date THEN true
        ELSE false
  END AS entrega_no_prazo
FROM {{ ref('silver_orders') }} AS o
LEFT JOIN {{ ref('silver_customers') }} AS c
    ON o.customer_id = c.customer_id
LEFT JOIN itens AS i
    ON o.order_id = i.order_id
LEFT JOIN pagamentos AS p
    ON o.order_id = p.order_id
LEFT JOIN {{ ref('silver_reviews') }} AS r
    ON o.order_id = r.order_id
WHERE o.order_id IS NOT NULL