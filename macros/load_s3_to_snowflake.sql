{% macro load_s3_customer() %}
  {% set copy_sql %}
    COPY INTO MYDESK.PUBLIC.STAGE_CUSTOMER (
      C_CUSTKEY, C_NAME, C_ADDRESS, C_NATIONKEY, C_PHONE, C_ACCTBAL, C_MKTSEGMENT
    )
    FROM @MYDESK.PUBLIC.MY_AWS_S3_STAGE
    FILE_FORMAT = (TYPE = 'CSV' FIELD_OPTIONALLY_ENCLOSED_BY = '"' SKIP_HEADER = 1)
    PATTERN = '.*\.csv'
    ON_ERROR = 'ABORT_STATEMENT';
  {% endset %}

  {% do run_query(copy_sql) %}
  {{ log("Successfully loaded data from S3 stage into STAGE_CUSTOMER", info=True) }}
{% endmacro %}