# Bank Loan dbt Warehouse

A SQL warehouse built with dbt and DuckDB on top of the loan dataset from my [Bank Loan Risk Analysis](https://github.com/nikhilasoliya00/Bank-Loan-Risk-Analysis) project. The earlier project answered business questions with ad hoc MySQL queries and a Power BI dashboard. This project turns the same logic into tested, documented and version-controlled models, so every KPI is defined once and can be checked automatically.

## Project Objectives

- Load the raw loan file as it is and do all cleaning and typing in one staging model
- Define the business logic (good and bad loans, DTI and income bands) once, in one place
- Build marts for the KPIs used in the Power BI dashboard: portfolio totals, monthly trend with month-over-month change, and performance by segment
- Test the data and the models: uniqueness, accepted values, ranges, a unit test for the classification rules, and reconciliation tests between marts
- Verify the final numbers against an independent pandas calculation
- Run everything automatically on every push with GitHub Actions

## Repository Structure

```
Bank-Loan-dbt-Warehouse/
├── dataset/
│   └── financial_loan.csv                 # Raw data (38,576 loans)
├── models/
│   ├── staging/
│   │   ├── _sources.yml                   # Raw file declared as a source, with tests
│   │   ├── _staging.yml                   # Tests for stg_loans
│   │   └── stg_loans.sql                  # Rename, trim and type the raw columns
│   ├── intermediate/
│   │   ├── _intermediate.yml              # Tests and a unit test
│   │   └── int_loans_enriched.sql         # Loan class, issue month, DTI and income bands
│   └── marts/
│       ├── _marts.yml                     # Tests for the marts
│       ├── fct_loans.sql                  # One row per loan
│       ├── mart_portfolio_kpis.sql        # Headline numbers: all, good and bad loans
│       ├── mart_monthly_kpis.sql          # Monthly KPIs with month-over-month change
│       └── mart_segment_performance.sql   # KPIs by purpose, grade, state, term and more
├── macros/
│   ├── loan_class.sql                     # Good / bad loan rule, driven by dbt_project.yml
│   └── portfolio_kpis.sql                 # The KPI columns shared by every mart
├── tests/
│   ├── generic/between_values.sql         # Custom reusable test
│   └── assert_*.sql                       # Reconciliation tests between marts
├── scripts/
│   └── verify_with_pandas.py              # Independent check of the final numbers
├── images/                                # Lineage diagram and chart used in this README
├── .github/workflows/ci.yml               # Builds, tests and verifies on every push
├── dbt_project.yml                        # dbt project settings and the good / bad loan lists
├── profiles.yml                           # DuckDB connection
├── requirements.txt                       # Python dependencies
├── .gitignore
└── README.md
```

## Dataset

The raw file `dataset/financial_loan.csv` has 38,576 loan applications issued between January and December 2021, with 24 columns: loan amount, interest rate, DTI, grade, purpose, state, term, loan status, dates and total payment received. It is the same file used in the Bank Loan Risk Analysis project.

Two things to know about the file:
- `int_rate` and `dti` are stored as fractions (0.1527 means 15.27%), so the marts multiply by 100 for display
- Dates are written `dd-mm-yyyy`, and the issue dates in the file end on 12 December 2021, so December is a partial month. `mart_monthly_kpis` flags it with `is_partial_month`

## Methodology

**1. Staging (`stg_loans`)**: The raw CSV is declared as a dbt source and read with every column as text. The staging model is the only place where columns are renamed and typed: dates are parsed from `dd-mm-yyyy`, `' 36 months'` becomes the integer `36`, and empty strings become `NULL`. A malformed value fails the build instead of turning into a wrong number.

**2. Intermediate (`int_loans_enriched`)**: Adds the business logic.
- `loan_class`: Fully Paid and Current are Good Loans, Charged Off is a Bad Loan. The two lists live in `dbt_project.yml`, so changing the definition is a one-line change
- `issue_month`, `dti_band` and `income_band` for slicing

**3. Marts**

| Model | Grain | Purpose |
|-------|-------|---------|
| `fct_loans` | One row per loan | Single source for every mart and for BI tools |
| `mart_portfolio_kpis` | All loans, good loans, bad loans | Total applications, funded amount, amount received, collection ratio, average interest rate, average DTI, good and bad loan % |
| `mart_monthly_kpis` | One row per issue month | The same KPIs plus month-over-month change (the dashboard's MTD vs PMTD cards) |
| `mart_segment_performance` | One row per value of each dimension | The same KPIs by purpose, grade, state, term, employment length, home ownership and verification status |

The KPI columns are defined once in the `portfolio_kpis` macro, so the numbers cannot differ between tables.

**4. Testing**: `dbt build` runs all of these:

| Test type | Example |
|-----------|---------|
| Unique and not null | `loan_id` and `member_id` are unique and never null |
| Accepted values | `loan_status` must be Fully Paid, Current or Charged Off, so a new status fails the build instead of being silently ignored |
| Custom generic test | `between_values` checks that rates and DTI are between 0 and 1 |
| Unit test | The classification and band rules are checked on hand-written rows, including the band edges and an unknown status |
| Reconciliation | Monthly totals must equal the fact table, and slicing by any dimension must still add up to the whole portfolio |

**5. Independent verification**: `scripts/verify_with_pandas.py` recomputes the portfolio, monthly and segment KPIs with pandas directly from the CSV and compares them with the tables dbt built. CI fails if any number differs.

## Key Results

Computed from the full file (the pandas check confirms that the dbt marts produce the same values):

| KPI | Value |
|-----|-------|
| Total loan applications | 38,576 |
| Total funded amount | 435,757,075 |
| Total amount received | 473,070,933 |
| Average interest rate | 12.05% |
| Average DTI | 13.33% |
| Good loans | 86.18% |
| Bad loans | 13.82% |
| Collection ratio (amount received / amount funded) | 1.086 |

**Bad loan rate by grade**

| Grade | A | B | C | D | E | F | G |
|-------|---|---|---|---|---|---|---|
| Charged off | 5.70% | 11.50% | 16.02% | 20.69% | 24.80% | 30.25% | 31.31% |

### Visuals

| Model lineage | Funded amount by issue month |
|---|---|
| ![Model lineage](images/model_lineage.png) | ![Funded amount by month](images/monthly_funded_amount.png) |

### Insights

- The share of charged-off loans rises with every grade step, from 5.70% for grade A to 31.31% for grade G.
- 60-month loans are charged off at 22.34%, against 10.71% for 36-month loans.
- Debt consolidation is the largest purpose: 47.22% of applications and 232.5 million of the amount funded.
- Applications grew from 2,332 in January to 4,035 in November (+73.0%) and the funded amount grew by 90.8% over the same months.
- Charged-off loans have paid back 56.9% of the amount funded so far, while fully paid loans returned 117.1%.

> **Note:** The issue dates in the file end on 12 December 2021, so December is a partial month and is flagged with `is_partial_month` in `mart_monthly_kpis`. Month-over-month changes for December should not be compared with full months.

## Getting Started

```bash
# 1. Clone the repository
git clone https://github.com/nikhilasoliya00/Bank-Loan-dbt-Warehouse.git
cd Bank-Loan-dbt-Warehouse

# 2. (Optional) create a virtual environment
python -m venv venv
source venv/bin/activate        # Windows: venv\Scripts\activate

# 3. Install dependencies
pip install -r requirements.txt

# 4. Build all models and run all tests
dbt build --profiles-dir .

# 5. Compare the marts with the independent pandas calculation
python scripts/verify_with_pandas.py

# 6. Browse the documentation and lineage graph
dbt docs generate --profiles-dir .
dbt docs serve --profiles-dir .
```

The warehouse is created as `bank_loan.duckdb` in the project folder. You can open it with the DuckDB CLI or any SQL tool, for example:

```sql
SELECT * FROM mart_monthly_kpis ORDER BY issue_month;
```

## Learning Outcomes

- Dimensional modelling with dbt: staging, intermediate and mart layers
- Writing reusable SQL with Jinja macros
- Testing data and models: generic, singular and unit tests
- Reconciling outputs between tables and against an independent calculation
- Running a build and its tests automatically with GitHub Actions

## Tech Stack

SQL, dbt Core, DuckDB, Python, Pandas, GitHub Actions

## Author

**Nikhil Asoliya**: [GitHub](https://github.com/nikhilasoliya00)
