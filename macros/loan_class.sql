{# Turns a Python list into a SQL list: ['a', 'b'] -> 'a', 'b' #}
{% macro quote_list(values) %}
    {%- for v in values -%}'{{ v }}'{%- if not loop.last %}, {% endif -%}{%- endfor -%}
{% endmacro %}

{# Good / bad loan classification, driven by the lists in dbt_project.yml #}
{% macro loan_class(status_column) %}
    case
        when {{ status_column }} in ({{ quote_list(var('good_loan_statuses')) }}) then 'Good Loan'
        when {{ status_column }} in ({{ quote_list(var('bad_loan_statuses')) }}) then 'Bad Loan'
        else 'Unclassified'
    end
{% endmacro %}
