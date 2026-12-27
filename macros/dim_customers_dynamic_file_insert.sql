{% macro dim_customers_dynamic_file_insert(file_name) %}

{# Matches exact file like customers_batch_1.csv.txt (or with optional _YYYYMMDDHHMMSS timestamp) #}
{% set pattern = '.*' ~ file_name ~ '.*[.]txt$' %}

    {% set copy_sql %}

        COPY INTO MYDESK.PUBLIC.STAGE_CUSTOMER (
            C_CUSTKEY,
            C_NAME,
            C_ADDRESS,
            C_NATIONKEY,
            C_PHONE,
            C_ACCTBAL,
            C_MKTSEGMENT
        )
        FROM @MYDESK.PUBLIC.MY_AWS_S3_STAGE
        PATTERN = '{{ pattern }}'
        FILE_FORMAT = (
            TYPE = 'CSV'
            FIELD_OPTIONALLY_ENCLOSED_BY = '"'
            SKIP_HEADER = 1
        )
        ON_ERROR = 'CONTINUE';

    {% endset %}

    {% do log("Starting S3 file loading... " ~ file_name, info=True) %}

    {% set result = run_query(copy_sql) %}

    {% do log("S3 file loading completed. " ~ file_name ~ " | " ~ copy_sql, info=True) %}

{% set truncate_stage_customer_derived %}

    TRUNCATE TABLE MYDESK.PUBLIC.STAGE_CUSTOMER_DERIVED;

{% endset %}

{% set v_truncate_stage_customer_derived = run_query(truncate_stage_customer_derived) %}

{% set insert_into_stage_customer_derived %}

    INSERT INTO MYDESK.PUBLIC.STAGE_CUSTOMER_DERIVED
    (
        C_CUSTKEY,
        C_NAME,
        C_ADDRESS,
        C_NATIONKEY,
        C_PHONE,
        C_ACCTBAL,
        C_MKTSEGMENT,
        PROCESSED_AT
    )

    WITH TRANSFORMED_DATA AS
    (
        SELECT
            C_CUSTKEY,
            TRIM(C_NAME) AS C_NAME,
            TRIM(C_ADDRESS) AS C_ADDRESS,
            C_NATIONKEY,
            TRIM(C_PHONE) AS C_PHONE,
            C_ACCTBAL,
            UPPER(TRIM(C_MKTSEGMENT)) AS C_MKTSEGMENT,
            INSERT_GMT_TIMESTAMP
        FROM MYDESK.PUBLIC.STAGE_CUSTOMER
    ),

    VALIDATED_DATA AS
    (
        SELECT *
        FROM TRANSFORMED_DATA
        WHERE C_CUSTKEY IS NOT NULL
          AND C_NAME IS NOT NULL
          AND C_NATIONKEY IS NOT NULL
          AND C_ACCTBAL IS NOT NULL
          AND C_MKTSEGMENT IS NOT NULL
    ),

    DEDUPLICATED_DATA AS
    (
        SELECT *
        FROM VALIDATED_DATA
        QUALIFY ROW_NUMBER() OVER
        (
            PARTITION BY C_CUSTKEY
            ORDER BY INSERT_GMT_TIMESTAMP DESC
        ) = 1
    )

    SELECT
        C_CUSTKEY,
        C_NAME,
        C_ADDRESS,
        C_NATIONKEY,
        C_PHONE,
        C_ACCTBAL,
        C_MKTSEGMENT,
        CURRENT_TIMESTAMP()::TIMESTAMP_NTZ
    FROM DEDUPLICATED_DATA;

{% endset %}

{% set v_stage_customer_derived = run_query(insert_into_stage_customer_derived) %}

{% set delete_dim_customer %}

    DELETE FROM MYDESK.PUBLIC.DIM_CUSTOMER
    WHERE C_CUSTKEY IN
    (
        SELECT C_CUSTKEY
        FROM MYDESK.PUBLIC.STAGE_CUSTOMER_DERIVED
    );

{% endset %}

{% set v_delete_dim_customer = run_query(delete_dim_customer) %}

{% set insert_dim_customer %}

    INSERT INTO MYDESK.PUBLIC.DIM_CUSTOMER
    (
        C_CUSTKEY,
        C_NAME,
        C_ADDRESS,
        C_NATIONKEY,
        C_PHONE,
        C_ACCTBAL,
        C_MKTSEGMENT,
        DW_CREATED_AT,
        DW_UPDATED_AT
    )
    SELECT
        C_CUSTKEY,
        C_NAME,
        C_ADDRESS,
        C_NATIONKEY,
        C_PHONE,
        C_ACCTBAL,
        C_MKTSEGMENT,
        CURRENT_TIMESTAMP()::TIMESTAMP_NTZ,
        CURRENT_TIMESTAMP()::TIMESTAMP_NTZ
    FROM MYDESK.PUBLIC.STAGE_CUSTOMER_DERIVED;

{% endset %}

{% set v_insert_dim_customer = run_query(insert_dim_customer) %}

{% set archive_file %}

    COPY FILES INTO @MYDESK.PUBLIC.MY_AWS_S3_STAGE/Archieve_Files/
    FROM @MYDESK.PUBLIC.MY_AWS_S3_STAGE/
    PATTERN = '{{ pattern }}'
    DETAILED_OUTPUT = TRUE;

{% endset %}

{% do log("Starting customer file archival...", info=True) %}

{% set v_archive_file = run_query(Archieve_Files) %}

{% do log("Customer file archival completed.", info=True) %}

{% endmacro %}