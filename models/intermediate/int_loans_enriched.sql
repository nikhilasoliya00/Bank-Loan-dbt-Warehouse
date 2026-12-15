{# Business logic lives here: loan class, issue month and the risk bands used for slicing. #}
select
    *,
    {{ loan_class('loan_status') }} as loan_class,
    cast(date_trunc('month', issue_date) as date) as issue_month,
    case
        when dti < 0.10 then 'Under 10%'
        when dti < 0.20 then '10% to 19%'
        else '20% and above'
    end as dti_band,
    case
        when annual_income < 30000 then 'Under 30k'
        when annual_income < 60000 then '30k to 59k'
        when annual_income < 100000 then '60k to 99k'
        else '100k and above'
    end as income_band
from {{ ref('stg_loans') }}
