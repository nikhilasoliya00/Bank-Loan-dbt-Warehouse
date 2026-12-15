{# Same KPIs sliced by each business dimension, stacked into one tall table. #}
{% set dimensions = [
    'purpose', 'grade', 'state_code', 'term_months',
    'employment_length', 'home_ownership', 'verification_status'
] %}

{% for dimension in dimensions %}
select
    '{{ dimension }}' as segment_type,
    cast({{ dimension }} as varchar) as segment_value,
    {{ portfolio_kpis() }}
from {{ ref('fct_loans') }}
group by 1, 2
{% if not loop.last %}union all{% endif %}
{% endfor %}
