WITH datas AS (
    SELECT DISTINCT DATE(order_purchase_timestamp) AS data
    FROM {{ ref('silver_orders') }}
    WHERE order_purchase_timestamp IS NOT NULL
)

SELECT
    TO_CHAR(data, 'YYYYMMDD') AS date_id,
    data,
    EXTRACT(DAY FROM data) AS dia,
    EXTRACT(MONTH FROM data) AS mes,
    EXTRACT(YEAR FROM data) AS ano,
    EXTRACT(QUARTER FROM data) AS trimestre,
    TO_CHAR(data, 'Day') AS dia_semana,
    CASE 
        WHEN EXTRACT(DOW FROM data) IN (0, 6) THEN true
        ELSE false
    END AS is_fim_de_semana
FROM datas
ORDER BY data