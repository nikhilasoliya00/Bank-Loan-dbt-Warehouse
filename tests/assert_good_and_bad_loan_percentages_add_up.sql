-- Every loan is either good or bad (the accepted_values test on loan_class guarantees it),
-- so the two percentages must add up to 100 in every month.
select issue_month, good_loan_pct, bad_loan_pct
from {{ ref('mart_monthly_kpis') }}
where abs(good_loan_pct + bad_loan_pct - 100) > 0.02
