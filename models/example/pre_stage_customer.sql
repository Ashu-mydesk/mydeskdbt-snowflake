{{
    config(
        materialized='incremental',
        incremental_strategy='append',
        alias='PRE_STAGE_CUSTOMER'
    )
}}

{% set target_date = var('run_date') if var('run_date') != '' else "CONVERT_TIMEZONE('UTC', CURRENT_TIMESTAMP())::DATE" %}

WITH run_metadata AS (
    SELECT 
        {% if var('run_date') != '' %}
            '{{ var("run_date") }}'::DATE AS batch_date,
        {% else %}
            CONVERT_TIMEZONE('UTC', CURRENT_TIMESTAMP())::DATE AS batch_date,
        {% endif %}
        CONVERT_TIMEZONE('UTC', CURRENT_TIMESTAMP())::TIMESTAMP_NTZ AS gmt_ts
)

SELECT 
    src.C_CUSTKEY,
    src.C_NAME,
    src.C_ADDRESS,
    src.C_NATIONKEY,
    src.C_PHONE,
    src.C_ACCTBAL,
    src.C_MKTSEGMENT,
    src.C_COMMENT,
    m.batch_date AS BATCH_DATE,
    TO_CHAR(m.batch_date, 'YYYYMMDD') || TO_CHAR(m.gmt_ts, 'HH24MISS') AS JOB_LOAD_NUMBER,
    m.gmt_ts AS GMT_INSERT_TS
FROM {{ source('tpch_raw', 'CUSTOMER') }} src
CROSS JOIN run_metadata m

{% if is_incremental() %}
WHERE NOT EXISTS (
    -- Do not reload customer keys from previous days
    SELECT 1 
    FROM {{ this }} pre
    WHERE pre.C_CUSTKEY = src.C_CUSTKEY
)
AND NOT EXISTS (
    -- Guard: Do not insert again if this specific run_date was already processed
    SELECT 1 
    FROM {{ this }} same_day
    WHERE same_day.BATCH_DATE = m.batch_date
)
{% endif %}

ORDER BY src.C_CUSTKEY ASC
LIMIT {{ var('batch_limit') }}