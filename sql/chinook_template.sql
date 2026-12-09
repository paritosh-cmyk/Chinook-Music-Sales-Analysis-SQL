/* =====================================================================
   CHINOOK MUSIC STORE — STUDENT ANSWER TEMPLATE
   ===================================================================== */

USE chinook;


/* =====================================================================
   OBJECTIVE QUESTIONS
   ===================================================================== */

-- O1
-- Does any table have missing values or duplicates? If yes how would you
-- handle it ?

-- code 1

SELECT
    customer_id,
    COUNT(*) AS cnt
FROM customer
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- code 2 
SELECT
    SUM(company IS NULL) AS null_company,
    SUM(state IS NULL) AS null_state,
    SUM(postal_code IS NULL) AS null_postal_code,
    SUM(phone IS NULL) AS null_phone,
    SUM(fax IS NULL) AS null_fax
FROM customer;


-- code 3 
SELECT
    SUM(composer IS NULL) AS null_composer,
    SUM(album_id IS NULL) AS null_album_id,
    SUM(genre_id IS NULL) AS null_genre_id
FROM track;

-- O2
-- Find the top-selling tracks and top artist in the USA and identify their
-- most famous genres.

-- code -1 
SELECT 
    t.name AS track_name,
    ar.name AS artist_name,
    g.name AS genre_name,
    SUM(il.unit_price * il.quantity) AS revenue,
    SUM(il.quantity) AS units_sold
FROM invoice i
JOIN invoice_line il 
    ON i.invoice_id = il.invoice_id
JOIN track t 
    ON il.track_id = t.track_id
JOIN album al 
    ON t.album_id = al.album_id
JOIN artist ar 
    ON al.artist_id = ar.artist_id
JOIN genre g 
    ON t.genre_id = g.genre_id
WHERE i.billing_country = 'USA'
GROUP BY t.track_id, t.name, ar.name, g.name
ORDER BY revenue DESC

-- code 2 
SELECT 
    ar.name AS artist_name,
    SUM(il.unit_price * il.quantity) AS revenue,
    SUM(il.quantity) AS units_sold
FROM invoice i
JOIN invoice_line il 
    ON i.invoice_id = il.invoice_id
JOIN track t 
    ON il.track_id = t.track_id
JOIN album al 
    ON t.album_id = al.album_id
JOIN artist ar 
    ON al.artist_id = ar.artist_id
WHERE i.billing_country = 'USA'
GROUP BY ar.artist_id, ar.name
ORDER BY revenue DESC
LIMIT 5;

-- O3
-- What is the customer demographic breakdown (age, gender, location) of
-- Chinook's customer base?

-- code 1
SELECT
    country,
    state,
    city,
    COUNT(customer_id) AS customer_count
FROM customer
GROUP BY country, state, city
ORDER BY country, state, city;


-- code 2 

SELECT
    country,
    COUNT(customer_id) AS customer_count
FROM customer
GROUP BY country
ORDER BY customer_count DESC;



-- O4
-- Calculate the total revenue and number of invoices for each country, state,
-- and city:

SELECT
    billing_country AS country,
    billing_state AS state,
    billing_city AS city,
    COUNT(invoice_id) AS num_invoices,
    SUM(total) AS total_revenue
FROM invoice
GROUP BY billing_country, billing_state, billing_city
ORDER BY country, state, city;




-- O5
-- Find the top 5 customers by total revenue in each country


WITH customer_revenue AS (
    SELECT
        c.country,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        SUM(i.total) AS total_revenue
    FROM customer c
    JOIN invoice i
        ON c.customer_id = i.customer_id
    GROUP BY
        c.country,
        c.customer_id,
        c.first_name,
        c.last_name
),
ranked_customers AS (
    SELECT
        country,
        customer_name,
        total_revenue,
        ROW_NUMBER() OVER (
            PARTITION BY country
            ORDER BY total_revenue DESC
        ) AS rnk
    FROM customer_revenue
)
SELECT
    country,
    customer_name,
    total_revenue,
    rnk
FROM ranked_customers
WHERE rnk <= 5
ORDER BY country, rnk;

-- O6
-- Identify the top-selling track for each customer

WITH customer_tracks AS (
    SELECT
        i.customer_id,
        t.track_id,
        t.name AS track_name,
        SUM(il.quantity) AS units
    FROM invoice i
    JOIN invoice_line il
        ON i.invoice_id = il.invoice_id
    JOIN track t
        ON il.track_id = t.track_id
    GROUP BY
        i.customer_id,
        t.track_id,
        t.name
),
ranked_tracks AS (
    SELECT
        customer_id,
        track_name,
        units,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY units DESC
        ) AS rnk
    FROM customer_tracks
)
SELECT
    customer_id,
    track_name,
    units
FROM ranked_tracks
WHERE rnk = 1
ORDER BY customer_id;


-- O7
-- Are there any patterns or trends in customer purchasing behavior (e.g.,
-- frequency of purchases, preferred payment methods, average order value)?

-- code-1
SELECT
    AVG(i.total) AS avg_order_value,
    COUNT(i.invoice_id) / COUNT(DISTINCT i.customer_id) AS avg_invoices_per_customer,
    (
        SELECT COUNT(*)
        FROM invoice_line
    ) / COUNT(i.invoice_id) AS avg_tracks_per_invoice
FROM invoice i;

-- code 2

SELECT
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    COUNT(i.invoice_id) AS num_orders,
    AVG(i.total) AS avg_order_value,
    SUM(i.total) AS total_spend,
    DATEDIFF(MAX(i.invoice_date), MIN(i.invoice_date)) AS tenure_days
FROM customer c
JOIN invoice i
    ON c.customer_id = i.customer_id
GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name
ORDER BY c.customer_id;


-- O8
-- What is the customer churn rate?

WITH customer_last_purchase AS (
    SELECT
        c.customer_id,
        MAX(i.invoice_date) AS last_purchase_date
    FROM customer c
    LEFT JOIN invoice i
        ON c.customer_id = i.customer_id
    GROUP BY c.customer_id
)
SELECT
    COUNT(*) AS total_customers,
    SUM(
        CASE
            WHEN DATEDIFF(
                (SELECT MAX(invoice_date) FROM invoice),
                last_purchase_date
            ) > 90
            THEN 1
            ELSE 0
        END
    ) AS churned_customers,
    ROUND(
        100.0 * SUM(
            CASE
                WHEN DATEDIFF(
                    (SELECT MAX(invoice_date) FROM invoice),
                    last_purchase_date
                ) > 90
                THEN 1
                ELSE 0
            END
        ) / COUNT(*),
        2
    ) AS churn_rate_pct
FROM customer_last_purchase;


-- O9
-- Calculate the percentage of total sales contributed by each genre in the
-- USA and identify the best-selling genres and artists.

SELECT
    g.name AS genre,
    SUM(il.unit_price * il.quantity) AS genre_revenue,
    ROUND(
        100 * SUM(il.unit_price * il.quantity) /
        (
            SELECT SUM(il2.unit_price * il2.quantity)
            FROM invoice i2
            JOIN invoice_line il2
                ON i2.invoice_id = il2.invoice_id
            WHERE i2.billing_country = 'USA'
        ),
        2
    ) AS pct_of_usa_sales
FROM invoice i
JOIN invoice_line il
    ON i.invoice_id = il.invoice_id
JOIN track t
    ON il.track_id = t.track_id
JOIN genre g
    ON t.genre_id = g.genre_id
WHERE i.billing_country = 'USA'
GROUP BY g.genre_id, g.name
ORDER BY genre_revenue DESC;

-- O10
-- Find customers who have purchased tracks from at least 3 different genres

SELECT
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    COUNT(DISTINCT t.genre_id) AS distinct_genres
FROM customer c
JOIN invoice i
    ON c.customer_id = i.customer_id
JOIN invoice_line il
    ON i.invoice_id = il.invoice_id
JOIN track t
    ON il.track_id = t.track_id
GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name
HAVING COUNT(DISTINCT t.genre_id) >= 3
ORDER BY c.customer_id;

-- O11
-- Rank genres based on their sales performance in the USA


SELECT
    g.name AS genre,
    SUM(il.unit_price * il.quantity) AS revenue,
    RANK() OVER (
        ORDER BY SUM(il.unit_price * il.quantity) DESC
    ) AS sales_rank
FROM invoice i
JOIN invoice_line il
    ON i.invoice_id = il.invoice_id
JOIN track t
    ON il.track_id = t.track_id
JOIN genre g
    ON t.genre_id = g.genre_id
WHERE i.billing_country = 'USA'
GROUP BY
    g.genre_id,
    g.name
ORDER BY sales_rank;

-- O12
-- Identify customers who have not made a purchase in the last 3 months


WITH customer_last_purchase AS (
    SELECT
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        MAX(i.invoice_date) AS last_purchase_date
    FROM customer c
    LEFT JOIN invoice i
        ON c.customer_id = i.customer_id
    GROUP BY
        c.customer_id,
        c.first_name,
        c.last_name
)
SELECT
    customer_id,
    customer_name,
    last_purchase_date
FROM customer_last_purchase
WHERE last_purchase_date < (
    SELECT DATE_SUB(MAX(invoice_date), INTERVAL 3 MONTH)
    FROM invoice
)
ORDER BY last_purchase_date;


/* =====================================================================
   SUBJECTIVE QUESTIONS
   ===================================================================== */

-- S1
-- Recommend the three albums from the new record label that should be
-- prioritised for advertising and promotion in the USA based on genre
-- sales analysis.


SELECT 
    a.title AS album,
    ar.name AS artist,
    SUM(il.quantity) AS total_units,
    SUM(il.unit_price * il.quantity) AS total_sales
FROM invoice i
JOIN invoice_line il 
    ON i.invoice_id = il.invoice_id
JOIN track t 
    ON il.track_id = t.track_id
JOIN album a 
    ON t.album_id = a.album_id
JOIN artist ar 
    ON a.artist_id = ar.artist_id
JOIN genre g 
    ON t.genre_id = g.genre_id
WHERE i.billing_country = 'USA'
  AND g.name = (
      SELECT g2.name
      FROM invoice i2
      JOIN invoice_line il2 
          ON i2.invoice_id = il2.invoice_id
      JOIN track t2 
          ON il2.track_id = t2.track_id
      JOIN genre g2 
          ON t2.genre_id = g2.genre_id
      WHERE i2.billing_country = 'USA'
      GROUP BY g2.genre_id, g2.name
      ORDER BY SUM(il2.quantity * il2.unit_price) DESC
      LIMIT 1
  )
GROUP BY a.album_id, a.title, ar.artist_id, ar.name
ORDER BY total_sales DESC
LIMIT 3;

-- S2
-- Determine the top-selling genres in countries other than the USA and
-- identify any commonalities or differences.

SELECT 
    g.name AS genre,
    SUM(il.quantity) AS total_units,
    SUM(il.quantity * il.unit_price) AS total_sales
FROM invoice i
JOIN invoice_line il ON i.invoice_id = il.invoice_id
JOIN track t ON il.track_id = t.track_id
JOIN genre g ON t.genre_id = g.genre_id
WHERE i.billing_country <> 'USA'
GROUP BY g.genre_id, g.name
ORDER BY total_sales DESC;

-- S3
-- Customer Purchasing Behavior Analysis: How do the purchasing habits
-- (frequency, basket size, spending amount) of long-term customers differ
-- from those of new customers? What insights can these patterns provide
-- about customer loyalty and retention strategies?

WITH customer_metrics AS (
    SELECT
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,

        MIN(DATE(i.invoice_date)) AS first_purchase_date,

        COUNT(DISTINCT i.invoice_id) AS purchase_frequency,

        AVG(i.total) AS average_basket_size,

        SUM(il.unit_price * il.quantity) AS total_spending

    FROM customer c
    JOIN invoice i
        ON c.customer_id = i.customer_id
    JOIN invoice_line il
        ON i.invoice_id = il.invoice_id

    GROUP BY
        c.customer_id,
        c.first_name,
        c.last_name
),

customer_segments AS (
    SELECT
        *,
        CASE
            WHEN YEAR(first_purchase_date) = 2017
                THEN 'Long-term Customers'
            ELSE 'Newer Customers'
        END AS customer_segment

    FROM customer_metrics
)

SELECT
    customer_segment,
    COUNT(*) AS customer_count,
    ROUND(AVG(purchase_frequency), 2) AS avg_purchase_frequency,
    ROUND(AVG(average_basket_size), 2) AS avg_basket_size,
    ROUND(AVG(total_spending), 2) AS avg_total_spending

FROM customer_segments

GROUP BY customer_segment

ORDER BY customer_segment;

-- S4
-- Product Affinity Analysis: Which music genres, artists, or albums are
-- frequently purchased together by customers? How can this information
-- guide product recommendations and cross-selling initiatives?

SELECT
    g1.name AS genre_1,
    g2.name AS genre_2,
    COUNT(*) AS times_purchased_together
FROM invoice_line il1
JOIN invoice_line il2
    ON il1.invoice_id = il2.invoice_id
   AND il1.track_id < il2.track_id
JOIN track t1
    ON il1.track_id = t1.track_id
JOIN track t2
    ON il2.track_id = t2.track_id
JOIN genre g1
    ON t1.genre_id = g1.genre_id
JOIN genre g2
    ON t2.genre_id = g2.genre_id
GROUP BY g1.name, g2.name
ORDER BY times_purchased_together DESC
LIMIT 10;

-- S5
-- Regional Market Analysis: Do customer purchasing behaviors and churn rates
-- vary across different geographic regions or store locations? How might
-- these correlate with local demographic or economic factors?

SELECT
    c.country,
    COUNT(DISTINCT c.customer_id) AS customers,
    COUNT(i.invoice_id) AS total_purchases,
    ROUND(AVG(i.total), 2) AS avg_basket_size,
    ROUND(SUM(i.total), 2) AS total_sales
FROM customer c
JOIN invoice i
    ON c.customer_id = i.customer_id
GROUP BY c.country
ORDER BY total_sales DESC;

-- S6
-- Customer Risk Profiling: Based on customer profiles (age, gender, location,
-- purchase history), which customer segments are more likely to churn or
-- pose a higher risk of reduced spending? What factors contribute to this
-- risk?

SELECT
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    c.country,
    COUNT(i.invoice_id) AS purchase_frequency,
    ROUND(SUM(i.total), 2) AS total_spending,
    ROUND(AVG(i.total), 2) AS avg_basket_size
FROM customer c
JOIN invoice i
    ON c.customer_id = i.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name, c.country
ORDER BY purchase_frequency, total_spending;

-- S7
-- Customer Lifetime Value Modeling: How can you leverage customer data
-- (tenure, purchase history, engagement) to predict the lifetime value of
-- different customer segments? This could inform targeted marketing and
-- loyalty program strategies. Can you observe any common characteristics
-- or purchase patterns among customers who have stopped purchasing?

SELECT
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    c.country,
    MIN(i.invoice_date) AS first_purchase,
    MAX(i.invoice_date) AS last_purchase,
    DATEDIFF(MAX(i.invoice_date), MIN(i.invoice_date)) AS tenure_days,
    COUNT(i.invoice_id) AS purchase_frequency,
    ROUND(SUM(i.total), 2) AS total_spending,
    ROUND(AVG(i.total), 2) AS avg_basket_size
FROM customer c
JOIN invoice i
    ON c.customer_id = i.customer_id
GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name,
    c.country
ORDER BY total_spending DESC;

-- S8
-- If data on promotional campaigns (discounts, events, email marketing) is
-- available, how could you measure their impact on customer acquisition,
-- retention, and overall sales?




-- S9
-- How would you approach this problem, if the objective and subjective
-- questions weren't given?



-- S10
-- How can you alter the "Albums" table to add a new column named
-- "ReleaseYear" of type INTEGER to store the release year of each album?

ALTER TABLE album
ADD COLUMN ReleaseYear INTEGER;

-- S11
-- Chinook is interested in understanding the purchasing behavior of customers
-- based on their geographical location. They want to know the average
-- total amount spent by customers from each country, along with the number
-- of customers and the average number of tracks purchased per customer.
-- Write an SQL query to provide this information.

SELECT
    c.country,
    COUNT(DISTINCT c.customer_id) AS number_of_customers,
    ROUND(AVG(customer_spending), 2) AS avg_total_spent,
    ROUND(AVG(tracks_purchased), 2) AS avg_tracks_per_customer
FROM customer c
JOIN (
    SELECT
        i.customer_id,
        SUM(i.total) AS customer_spending,
        SUM(il.quantity) AS tracks_purchased
    FROM invoice i
    JOIN invoice_line il
        ON i.invoice_id = il.invoice_id
    GROUP BY i.customer_id
) x
    ON c.customer_id = x.customer_id
GROUP BY c.country
ORDER BY avg_total_spent DESC;




/* ===================================== END OF FILE ===================================== */
