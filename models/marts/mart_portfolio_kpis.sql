{# Headline numbers for the whole portfolio and for good vs bad loans. #}
select 'All loans' as portfolio_slice, {{ portfolio_kpis() }}
from {{ ref('fct_loans') }}

union all

select loan_class as portfolio_slice, {{ portfolio_kpis() }}
from {{ ref('fct_loans') }}
group by loan_class
