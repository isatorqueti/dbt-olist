import pandas as pd
from sqlalchemy import create_engine, text

engine = create_engine("postgresql+psycopg2://root:root@localhost:5432/olist")

arquivos = {
    "olist_customers_dataset.csv": "customers_raw",
    "olist_orders_dataset.csv": "orders_raw",
    "olist_order_items_dataset.csv": "order_items_raw",
    "olist_order_payments_dataset.csv": "payments_raw",
    "olist_order_reviews_dataset.csv": "reviews_raw",
    "olist_products_dataset.csv": "products_raw",
    "olist_sellers_dataset.csv": "sellers_raw",
    "product_category_name_translation.csv": "category_translation_raw",
}

with engine.begin() as conn:
    conn.execute(text("CREATE SCHEMA IF NOT EXISTS olist_bronze"))

for arquivo, tabela in arquivos.items():
    caminho = f"data/{arquivo}"
    df = pd.read_csv(caminho, dtype=str)
    df.to_sql(tabela, engine, schema="olist_bronze", if_exists="replace", index=False)
    print(f"{tabela}: {len(df)} linhas carregadas")