{# Staging: rename, trim and type the raw columns. One row per loan, no business logic. #}
with source as (

    select * from {{ source('raw', 'financial_loan') }}

),

typed as (

    select
        cast(id as bigint) as loan_id,
        cast(member_id as bigint) as member_id,

        upper(trim(address_state)) as state_code,
        upper(trim(application_type)) as application_type,
        upper(trim(home_ownership)) as home_ownership,
        trim(verification_status) as verification_status,
        trim(purpose) as purpose,

        nullif(trim(emp_title), '') as employer_title,
        nullif(trim(emp_length), '') as employment_length,

        upper(trim(grade)) as grade,
        upper(trim(sub_grade)) as sub_grade,
        trim(loan_status) as loan_status,

        -- the raw value is ' 36 months' (note the leading space)
        cast(split_part(trim(term), ' ', 1) as integer) as term_months,

        cast(strptime(issue_date, '%d-%m-%Y') as date) as issue_date,
        cast(strptime(last_payment_date, '%d-%m-%Y') as date) as last_payment_date,
        cast(strptime(next_payment_date, '%d-%m-%Y') as date) as next_payment_date,
        cast(strptime(last_credit_pull_date, '%d-%m-%Y') as date) as last_credit_pull_date,

        cast(loan_amount as integer) as loan_amount,
        cast(total_payment as integer) as total_payment,
        cast(installment as decimal(10, 2)) as installment,
        cast(int_rate as decimal(8, 4)) as interest_rate,   -- a fraction: 0.1527 means 15.27%
        cast(dti as decimal(8, 4)) as dti,                  -- a fraction as well
        cast(annual_income as decimal(14, 2)) as annual_income,
        cast(total_acc as integer) as total_accounts

    from source

)

select * from typed
