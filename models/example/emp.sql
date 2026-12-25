{{config(materialized='table')}}
select * from mydesk.public.emp
where emp_name='john'
