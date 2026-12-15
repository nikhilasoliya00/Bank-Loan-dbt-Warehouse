-- Reconciliation: slicing by any dimension must still add up to the full portfolio.
-- A row here means a dimension drops or double-counts loans.
with fact as (
    select count(*) as applications, sum(loan_amount) as funded
    from {{ ref('fct_loans') }}
),
per_segment_type as (
    select segment_type, sum(total_applications) as applications, sum(total_funded_amount) as funded
    from {{ ref('mart_segment_performance') }}
    group by segment_type
)
select per_segment_type.segment_type, per_segment_type.applications, per_segment_type.funded
from per_segment_type
cross join fact
where per_segment_type.applications != fact.applications
   or per_segment_type.funded != fact.funded
