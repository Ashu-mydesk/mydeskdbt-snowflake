{{
    config(
        materialized='incremental',
        incremental_strategy='delete+insert',
        unique_key='C_CUSTKEY',
        alias='DIM_CUSTOMER'
    )
}}

SELECT 
    C_CUSTKEY,
    COALESCE(C_NAME, '?') AS C_NAME,
    COALESCE(C_ADDRESS, '?') AS C_ADDRESS,
    C_NATIONKEY,
    COALESCE(C_PHONE, '?') AS C_PHONE,
    C_ACCTBAL,
    COALESCE(C_MKTSEGMENT, '?') AS C_MKTSEGMENT,
    COALESCE(C_COMMENT, '?') AS C_COMMENT,
    BATCH_DATE,
    COALESCE(JOB_LOAD_NUMBER, '?') AS JOB_LOAD_NUMBER,
    CONVERT_TIMEZONE('UTC', CURRENT_TIMESTAMP())::TIMESTAMP_NTZ AS GMT_INSERT_TS
FROM {{ ref('stage_customer') }}