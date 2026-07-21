WITH dedup AS (
    SELECT
    *,
    ROW_NUMBER() OVER (
        PARTITION BY order_id
        ORDER BY review_answer_timestamp DESC
) AS rn
FROM {{ source('olist_bronze', 'reviews_raw') }}
WHERE order_id IS NOT NULL
AND review_id IS NOT NULL
)

SELECT
    review_id,
    order_id,
    CAST(review_score AS INT) AS review_score,
    LOWER(TRIM(review_comment_title)) AS review_comment_title,
    LOWER(TRIM(review_comment_message)) AS review_comment_message,
    TO_TIMESTAMP(review_creation_date, 'YYYY-MM-DD HH24:MI:SS') AS review_creation_date,
    TO_TIMESTAMP(review_answer_timestamp, 'YYYY-MM-DD HH24:MI:SS') AS review_answer_timestamp
FROM dedup
WHERE rn = 1