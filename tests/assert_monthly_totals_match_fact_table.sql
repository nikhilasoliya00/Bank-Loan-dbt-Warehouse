-- Reconciliation: the monthly mart must add up to the fact table. Returns a row only if it does not.
with fact as (
    select count(*) as applications, sum(loan_amount) as funded, sum(total_payment) as received
    from {{ ref('fct_loans') }}
),
monthly as (
    select sum(total_applications) as applications, sum(total_funded_amount) as funded,
           sum(total_amount_received) as received
    from {{ ref('mart_monthly_kpis') }}
)
select *
from fact
cross join monthly
where fact.applications != monthly.applications
   or fact.funded != monthly.funded
   or fact.received != monthly.received
