SELECT
    seller_id,
    seller_zip_code_prefix,
    LOWER(TRIM(seller_city)) AS seller_city,
    UPPER(TRIM(seller_state)) AS seller_state
FROM {{ source('olist_bronze', 'sellers_raw') }}
WHERE seller_id IS NOT NULL