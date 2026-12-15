{# Monthly KPIs with month-over-month change (the Power BI "MTD vs PMTD" cards, as a table). #}
with monthly as (

    select
        issue_month,
        max(issue_date) as last_issue_date,
        {{ portfolio_kpis() }}
    from {{ ref('fct_loans') }}
    group by issue_month

)

select
    issue_month,
    total_applications,
    total_funded_amount,
    total_amount_received,
    collection_ratio,
    avg_interest_rate_pct,
    avg_dti_pct,
    good_loan_pct,
    bad_loan_pct,
    last_issue_date,

    -- the latest month in the file is usually incomplete; flag it so nobody compares it to a full month
    issue_month = (select max(issue_month) from monthly)
        and last_issue_date < last_day(issue_month) as is_partial_month,

    round(100.0 * (total_applications - lag(total_applications) over w)
        / nullif(lag(total_applications) over w, 0), 2) as applications_mom_pct,
    round(100.0 * (total_funded_amount - lag(total_funded_amount) over w)
        / nullif(lag(total_funded_amount) over w, 0), 2) as funded_amount_mom_pct,
    round(100.0 * (total_amount_received - lag(total_amount_received) over w)
        / nullif(lag(total_amount_received) over w, 0), 2) as amount_received_mom_pct

from monthly
window w as (order by issue_month)
order by issue_month
