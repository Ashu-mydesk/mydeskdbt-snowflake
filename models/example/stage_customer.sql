{{
    config(
        materialized='table',
        alias='STAGE_CUSTOMER'
    )
}}

WITH active_batch AS (
    SELECT 
        {% if var('run_date') != '' %}
            '{{ var("run_date") }}'::DATE AS target_batch_date
        {% else %}
            CONVERT_TIMEZONE('UTC', CURRENT_TIMESTAMP())::DATE AS target_batch_date
        {% endif %}
)

SELECT 
    COALESCE(pre.C_CUSTKEY, -1) AS C_CUSTKEY,
    COALESCE(pre.C_NAME, '?') AS C_NAME,
    COALESCE(pre.C_ADDRESS, '?') AS C_ADDRESS,
    COALESCE(pre.C_NATIONKEY, -1) AS C_NATIONKEY,
    COALESCE(pre.C_PHONE, '?') AS C_PHONE,
    COALESCE(pre.C_ACCTBAL, 0.00) AS C_ACCTBAL,
    COALESCE(pre.C_MKTSEGMENT, '?') AS C_MKTSEGMENT,
    COALESCE(pre.C_COMMENT, '?') AS C_COMMENT,
    pre.BATCH_DATE,
    COALESCE(pre.JOB_LOAD_NUMBER, '?') AS JOB_LOAD_NUMBER,
    CONVERT_TIMEZONE('UTC', CURRENT_TIMESTAMP())::TIMESTAMP_NTZ AS GMT_INSERT_TS
FROM {{ ref('pre_stage_customer') }} pre
JOIN active_batch ab
    ON pre.BATCH_DATE = ab.target_batch_date