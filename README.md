# olist-analytics-layer (versão dbt)

Camada analítica construída sobre o [Brazilian E-Commerce Dataset (Olist)](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), utilizando **PostgreSQL**, **Docker** e **dbt Core**.

Este projeto é uma reconstrução de um projeto anterior equivalente feito em **Dataform + BigQuery** ([link do repositório original](https://github.com/isatorqueti/olist-analytics-layer)). O objetivo foi validar na prática minha curva de adaptação entre as duas ferramentas: modelagem em camadas, testes de qualidade, documentação e versionamento.

---

## Stack

| Camada | Tecnologia |
|---|---|
| Ambiente | Docker + Docker Compose |
| Data Warehouse | PostgreSQL 16 |
| Transformação | dbt Core (`dbt-postgres`) |
| Gerenciamento de pacotes | uv |
| Qualidade | dbt Tests (genéricos + singular) |
| Versionamento | Git + GitHub |

---

## Arquitetura

Pipeline organizado em três camadas dentro do Postgres, seguindo a abordagem medallion.

### Bronze · `olist_bronze`
Dados brutos carregados a partir dos CSVs do dataset Olist via um script Python (`load_bronze.py`, usando pandas + SQLAlchemy), com todas as colunas mantidas como `TEXT` para preservar rastreabilidade e evitar falhas de parsing na ingestão. No projeto original em BigQuery essa camada era criada via *external tables* apontando para o Cloud Storage; aqui, como o ambiente é local, a carga é feita diretamente por script e o princípio (bronze fiel à fonte, sem transformação) é o mesmo.

### Silver · `models/staging`
Modelos dbt responsáveis por limpeza, tipagem e padronização — relação 1:1 com cada tabela bronze, sem nenhuma regra de negócio aplicada.

Transformações aplicadas:
- Conversão de datas: `TO_TIMESTAMP` com máscara `YYYY-MM-DD HH24:MI:SS` (equivalente ao `PARSE_TIMESTAMP` do BigQuery, com sintaxe de máscara diferente)
- Tipagem: `CAST` para campos numéricos (`INTEGER`, `FLOAT`)
- Padronização de texto: `LOWER`/`UPPER` + `TRIM` em cidades, estados e categorias
- Deduplicação: `ROW_NUMBER()` com `PARTITION BY` via CTE, para remover registros duplicados (ex: múltiplas avaliações por pedido, múltiplos clientes com o mesmo `customer_unique_id`)

### Gold · `models/marts`
Modelagem dimensional em **Star Schema**, usando `{{ ref() }}` para resolução automática de dependências entre camadas.

| Tabela | Tipo | Descrição |
|---|---|---|
| `fato_pedidos` | Fato | Métricas de pedidos: valor, frete, prazo, review score, entrega no prazo |
| `dim_cliente` | Dimensão | Clientes únicos (deduplicados por `customer_unique_id`) com cidade, estado e região do Brasil |
| `dim_produto` | Dimensão | Produtos com categoria traduzida e um seller associado |
| `dim_data` | Dimensão | Datas geradas a partir dos pedidos, com granularidade dia/mês/trimestre/ano |

---

## Qualidade de Dados

Testes implementados via **dbt Tests**: testes genéricos declarados em YAML e um teste singular customizado.

| Teste | Tipo | O que valida |
|---|---|---|
| `unique` + `not_null` em `dim_cliente.customer_id` | Genérico | Unicidade e integridade da chave da dimensão de cliente |
| `unique` + `not_null` em `dim_produto.product_id` | Genérico | Unicidade e integridade da chave da dimensão de produto |
| `not_null` em `order_id`, `customer_id`, `date_id` da `fato_pedidos` | Genérico | Campos essenciais da fato não podem ser nulos |
| `relationships` de `fato_pedidos` para `dim_cliente`/`dim_produto` | Genérico | Integridade referencial entre fato e dimensões |
| `assert_fato_valores_positivos` | Singular | `valor_produtos` e `valor_frete` sempre positivos |

**Resultado:** ✅ todos os testes passando contra os dados reais do dataset Olist.

Documentação gerada automaticamente via `dbt docs generate`, incluindo grafo de linhagem (DAG) navegável e descrição de modelos/colunas.

---

## Estrutura do Repositório

```
olist-dbt/
│
├── data/                              # CSVs do Kaggle (não versionados)
├── docker-compose.yml                 # sobe o Postgres local
├── load_bronze.py                     # carga da camada bronze
├── pyproject.toml / uv.lock           # dependências gerenciadas via uv
│
└── olist_analytics_layer/             # projeto dbt
    ├── dbt_project.yml
    ├── models/
    │   ├── staging/                   # camada silver
    │   │   ├── _sources.yml
    │   │   ├── _silver_models.yml
    │   │   └── silver_*.sql           # 8 modelos
    │   └── marts/                     # camada gold
    │       ├── _gold_models.yml
    │       ├── dim_cliente.sql
    │       ├── dim_produto.sql
    │       ├── dim_data.sql
    │       └── fato_pedidos.sql
    └── tests/
        └── assert_fato_valores_positivos.sql
```

---

## Dataform vs dbt — o que percebi construindo o mesmo projeto duas vezes

Depois de ter o mesmo projeto rodando nas duas ferramentas, alguns pontos ficaram bem mais claros do que quando eu só lia sobre a diferença entre elas:

- **Testes**: no Dataform, cada validação de qualidade (unicidade, nulos) é uma *assertion* — uma query SQL escrita à mão que precisa retornar zero linhas. No dbt, unicidade e nulos viraram testes genéricos declarados em uma linha de YAML (`tests: [unique, not_null]`), sem escrever SQL nenhum. Isso deixa o schema.yml muito mais legível — dá pra ver de relance quais colunas são chave e quais têm regra de negócio, sem abrir vários arquivos de assertion separados.

- **Documentação**: as duas ferramentas geram documentação, mas o `dbt docs generate` + `dbt docs serve` entrega um site local navegável, com grafo de linhagem interativo e o SQL compilado de cada modelo lado a lado com a documentação — algo que senti como mais imediato e mais "pronto para uso" do que a experiência de documentação dentro do console do Dataform.

- **Setup e ambiente**: o Dataform, sendo nativo do BigQuery, não exige nenhuma configuração de ambiente. O dbt Core, por outro lado, exige montar toda a infraestrutura ao redor (neste caso, Postgres via Docker, Python via uv, `profiles.yml`) antes de escrever o modelo.

- **Testes de negócio mais livres**: tanto assertion (Dataform) quanto teste singular (dbt) resolvem o mesmo problema e funcionam de forma idêntica. Ficou ainda mais claro que as duas ferramentas compartilham a mesma filosofia por trás.

No fim, a modelagem e o raciocínio de negócio (camadas, star schema, deduplicação, regras de qualidade) foram **idênticos** nos dois projetos — a curva de adaptação real esteve inteiramente na sintaxe  ao redor do SQL (`ref`/`source`, declaração de testes, setup de ambiente), não na lógica analítica em si.

---

## Como Reproduzir

**Pré-requisitos:** Docker Desktop, Python 3.11+, [uv](https://docs.astral.sh/uv/)

```bash
# 1. Subir o Postgres local
docker compose up -d

# 2. Instalar dependências
uv sync

# 3. Carregar a camada bronze a partir dos CSVs (baixe o dataset do Kaggle em data/)
uv run python load_bronze.py

# 4. Rodar o projeto dbt
cd olist_analytics_layer
uv run dbt run
uv run dbt test
uv run dbt docs generate
uv run dbt docs serve
```

---

## Sobre o Projeto

Este projeto foi construído como exercício prático de Analytics Engineering, com o objetivo específico de validar minha capacidade de adaptação entre Dataform e dbt, aplicando conceitos de:
- Arquitetura de dados em camadas (medallion architecture)
- Modelagem dimensional (Star Schema)
- Qualidade e governança de dados
- Boas práticas de engenharia analítica com dbt

## Desenvolvido por

- **Nome:** Isadora Torqueti
- **GitHub:** https://github.com/isatorqueti
- **LinkedIn:** https://www.linkedin.com/in/isadoratorqueti/