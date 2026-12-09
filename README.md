# Chinook Music Store — Sales & Customer Analysis

SQL data analytics project using the Chinook music-store database to explore sales performance, customer purchasing behaviour, genre and artist performance, regional markets, customer inactivity, and customer value.

## Repository contents

```text
Chinook_SQL_GitHub_Repo/
├── dataset/
│   └── chinook.sql
├── sql/
│   ├── chinook_template.sql
│   └── Chinook_Optimized_Solution.sql
└── docs/
    ├── Chinook_Updated_Solution.docx
    ├── Chinook_Updated_Presentation.pptx
    └── Chinook_Project_Overview.pptx
```

## Tools and SQL concepts

- SQL (Chinook relational database)
- JOINs, GROUP BY, HAVING, aggregate functions and subqueries
- Common Table Expressions (CTEs) and window functions
- Data quality checks, sales analysis, customer segmentation and inactivity analysis

## Analysis areas

- Customer and track data quality checks
- USA and international sales by track, artist and genre
- Customer purchase frequency, basket size and total spending
- Regional sales and customer behaviour
- Customer inactivity using the project's 90-day definition
- Customer value and business recommendations

## How to use

1. Import `dataset/chinook.sql` into a compatible SQL database (for example, MySQL).
2. Select the `chinook` database.
3. Open and run queries from `sql/Chinook_Optimized_Solution.sql`.
4. Refer to `sql/chinook_template.sql` for the original question-wise working template.
5. Read the solution document and presentations in `docs/` for explanations and findings.

## Important note about dashboard screenshots

The supplied source files contained the SQL database, SQL scripts, solution document and presentations, but did **not** contain the three separate dashboard screenshots requested for the GitHub repository. Therefore, no unrelated or newly generated chart images have been added as substitutes. The updated presentation contains analysis charts, but those are not the three dashboard screenshots. Add the original three dashboard image files when available.

## Data interpretation note

Customer inactivity/churn figures in this project use a project-defined 90-day period relative to the latest invoice date in the supplied dataset. This is an analytical definition, not a confirmed business churn label.
