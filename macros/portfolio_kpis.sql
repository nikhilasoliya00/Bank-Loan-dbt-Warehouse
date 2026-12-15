{# The KPI columns used by every mart, defined once so the numbers can never differ between tables #}
{% macro portfolio_kpis() %}
    count(*) as total_applications,
    sum(loan_amount) as total_funded_amount,
    sum(total_payment) as total_amount_received,
    round(sum(total_payment) * 1.0 / sum(loan_amount), 3) as collection_ratio,
    round(avg(interest_rate) * 100, 2) as avg_interest_rate_pct,
    round(avg(dti) * 100, 2) as avg_dti_pct,
    round(100.0 * count(*) filter (where loan_class = 'Good Loan') / count(*), 2) as good_loan_pct,
    round(100.0 * count(*) filter (where loan_class = 'Bad Loan') / count(*), 2) as bad_loan_pct
{% endmacro %}
