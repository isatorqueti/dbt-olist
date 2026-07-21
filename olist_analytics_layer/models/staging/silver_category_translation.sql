SELECT
    LOWER(TRIM(product_category_name)) AS product_category_name,
    LOWER(TRIM(product_category_name_english)) AS product_category_name_english
FROM {{ source('olist_bronze', 'category_translation_raw') }}
WHERE product_category_name IS NOT NULL