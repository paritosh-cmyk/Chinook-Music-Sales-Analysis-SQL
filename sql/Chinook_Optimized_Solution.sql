/* CHINOOK MUSIC STORE — UPDATED / OPTIMIZED SOLUTION
   Source of truth: supplied chinook.sql dataset
   Notes: CTEs reduce repeated joins/subqueries; summary outputs are used for charting.
*/
USE chinook;


-- O1
-- O1: Duplicate PK check + NULL profiles
SELECT customer_id, COUNT(*) AS cnt FROM customer GROUP BY customer_id HAVING COUNT(*) > 1;
SELECT SUM(company IS NULL) null_company, SUM(state IS NULL) null_state, SUM(postal_code IS NULL) null_postal_code, SUM(phone IS NULL) null_phone, SUM(fax IS NULL) null_fax FROM customer;
SELECT SUM(composer IS NULL) null_composer, SUM(album_id IS NULL) null_album_id, SUM(genre_id IS NULL) null_genre_id FROM track;


-- O2
WITH usa_sales AS (
 SELECT il.track_id, SUM(il.unit_price*il.quantity) revenue, SUM(il.quantity) units_sold
 FROM invoice i JOIN invoice_line il ON i.invoice_id=il.invoice_id
 WHERE i.billing_country='USA' GROUP BY il.track_id
)
SELECT t.name track_name, ar.name artist_name, g.name genre_name,
       ROUND(u.revenue,2) revenue, u.units_sold
FROM usa_sales u JOIN track t ON t.track_id=u.track_id
JOIN album a ON a.album_id=t.album_id JOIN artist ar ON ar.artist_id=a.artist_id
JOIN genre g ON g.genre_id=t.genre_id
ORDER BY u.revenue DESC LIMIT 5;;

-- Top 5 USA artists
WITH usa_sales AS (
 SELECT t.track_id, t.album_id, SUM(il.unit_price*il.quantity) revenue, SUM(il.quantity) units_sold
 FROM invoice i JOIN invoice_line il ON i.invoice_id=il.invoice_id
 JOIN track t ON t.track_id=il.track_id
 WHERE i.billing_country='USA' GROUP BY t.track_id, t.album_id
), artist_sales AS (
 SELECT a.artist_id, ar.name artist_name, SUM(u.revenue) revenue, SUM(u.units_sold) units_sold
 FROM usa_sales u JOIN album a ON a.album_id=u.album_id JOIN artist ar ON ar.artist_id=a.artist_id
 GROUP BY a.artist_id, ar.name
)
SELECT artist_name, ROUND(revenue,2) revenue, units_sold FROM artist_sales ORDER BY revenue DESC LIMIT 5;;


-- O3
-- O3: Location profile (age/gender are not available in the supplied customer table)
SELECT country,state,city,COUNT(*) customer_count FROM customer GROUP BY country,state,city ORDER BY country,state,city;
SELECT country,COUNT(*) customer_count FROM customer GROUP BY country ORDER BY customer_count DESC;


-- O4
SELECT billing_country country,billing_state state,billing_city city,COUNT(*) num_invoices,ROUND(SUM(total),2) total_revenue FROM invoice GROUP BY billing_country,billing_state,billing_city ORDER BY country,state,city;


-- O5
WITH customer_revenue AS (
 SELECT c.customer_id,c.country,CONCAT(c.first_name,' ',c.last_name) customer_name,SUM(i.total) total_revenue
 FROM customer c JOIN invoice i ON i.customer_id=c.customer_id
 GROUP BY c.customer_id,c.country,c.first_name,c.last_name
), ranked AS (
 SELECT country,customer_name,total_revenue,
 ROW_NUMBER() OVER(PARTITION BY country ORDER BY total_revenue DESC, customer_name) rnk
 FROM customer_revenue)
SELECT country,customer_name,ROUND(total_revenue,2) total_revenue,rnk FROM ranked WHERE rnk<=5 ORDER BY country,rnk;;


-- O6
WITH track_sales AS (
 SELECT i.customer_id,il.track_id,SUM(il.quantity) units
 FROM invoice i JOIN invoice_line il ON il.invoice_id=i.invoice_id
 GROUP BY i.customer_id,il.track_id), ranked AS (
 SELECT ts.customer_id,t.name track_name,ts.units,
 ROW_NUMBER() OVER(PARTITION BY ts.customer_id ORDER BY ts.units DESC,t.name) rnk
 FROM track_sales ts JOIN track t ON t.track_id=ts.track_id)
SELECT customer_id,track_name,units FROM ranked WHERE rnk=1 ORDER BY customer_id;;


-- O7
SELECT ROUND(AVG(total),2) avg_order_value,
 ROUND(COUNT(*)/COUNT(DISTINCT customer_id),2) avg_invoices_per_customer,
 ROUND((SELECT SUM(quantity) FROM invoice_line)*1.0/COUNT(*),2) avg_tracks_per_invoice
FROM invoice;;


-- O8
WITH last_purchase AS (SELECT c.customer_id,MAX(i.invoice_date) last_purchase_date FROM customer c LEFT JOIN invoice i ON i.customer_id=c.customer_id GROUP BY c.customer_id), ref AS (SELECT MAX(invoice_date) ref_date FROM invoice), churn AS (SELECT COUNT(*) total_customers,SUM(CASE WHEN DATEDIFF(ref_date,last_purchase_date)>90 THEN 1 ELSE 0 END) churned_customers FROM last_purchase CROSS JOIN ref)
SELECT total_customers,churned_customers,ROUND(100.0*churned_customers/total_customers,2) churn_rate_pct FROM churn;;


-- O9
WITH usa AS (SELECT t.genre_id,SUM(il.unit_price*il.quantity) revenue FROM invoice i JOIN invoice_line il ON il.invoice_id=i.invoice_id JOIN track t ON t.track_id=il.track_id WHERE i.billing_country='USA' GROUP BY t.genre_id), total AS (SELECT SUM(revenue) revenue FROM usa)
SELECT g.name genre,ROUND(u.revenue,2) genre_revenue,ROUND(100*u.revenue/total.revenue,2) pct_of_usa_sales,
RANK() OVER(ORDER BY u.revenue DESC) sales_rank
FROM usa u JOIN genre g ON g.genre_id=u.genre_id CROSS JOIN total ORDER BY sales_rank;;


-- O10
SELECT c.customer_id,CONCAT(c.first_name,' ',c.last_name) customer_name,COUNT(DISTINCT t.genre_id) distinct_genres FROM customer c JOIN invoice i ON i.customer_id=c.customer_id JOIN invoice_line il ON il.invoice_id=i.invoice_id JOIN track t ON t.track_id=il.track_id GROUP BY c.customer_id,c.first_name,c.last_name HAVING COUNT(DISTINCT t.genre_id)>=3 ORDER BY c.customer_id;


-- O11
WITH usa_genre AS (SELECT t.genre_id,SUM(il.unit_price*il.quantity) revenue FROM invoice i JOIN invoice_line il ON il.invoice_id=i.invoice_id JOIN track t ON t.track_id=il.track_id WHERE i.billing_country='USA' GROUP BY t.genre_id) SELECT g.name genre,ROUND(u.revenue,2) revenue,RANK() OVER(ORDER BY u.revenue DESC) sales_rank FROM usa_genre u JOIN genre g ON g.genre_id=u.genre_id ORDER BY sales_rank;


-- O12
WITH last_purchase AS (SELECT c.customer_id,CONCAT(c.first_name,' ',c.last_name) customer_name,MAX(i.invoice_date) last_purchase_date FROM customer c LEFT JOIN invoice i ON i.customer_id=c.customer_id GROUP BY c.customer_id,c.first_name,c.last_name), ref AS (SELECT DATE_SUB(MAX(invoice_date),INTERVAL 3 MONTH) cutoff FROM invoice) SELECT customer_id,customer_name,last_purchase_date FROM last_purchase CROSS JOIN ref WHERE last_purchase_date<cutoff ORDER BY last_purchase_date;


-- S1
WITH usa_genre AS (SELECT t.genre_id,SUM(il.unit_price*il.quantity) revenue FROM invoice i JOIN invoice_line il ON il.invoice_id=i.invoice_id JOIN track t ON t.track_id=il.track_id WHERE i.billing_country='USA' GROUP BY t.genre_id), top_genre AS (SELECT genre_id FROM usa_genre ORDER BY revenue DESC LIMIT 1) SELECT a.title album,ar.name artist,SUM(il.quantity) total_units,ROUND(SUM(il.unit_price*il.quantity),2) total_sales FROM invoice i JOIN invoice_line il ON il.invoice_id=i.invoice_id JOIN track t ON t.track_id=il.track_id JOIN album a ON a.album_id=t.album_id JOIN artist ar ON ar.artist_id=a.artist_id JOIN top_genre tg ON tg.genre_id=t.genre_id WHERE i.billing_country='USA' GROUP BY a.album_id,a.title,ar.artist_id,ar.name ORDER BY total_sales DESC LIMIT 3;


-- S2
SELECT g.name genre,SUM(il.quantity) total_units,ROUND(SUM(il.quantity*il.unit_price),2) total_sales FROM invoice i JOIN invoice_line il ON il.invoice_id=i.invoice_id JOIN track t ON t.track_id=il.track_id JOIN genre g ON g.genre_id=t.genre_id WHERE i.billing_country<>'USA' GROUP BY g.genre_id,g.name ORDER BY total_sales DESC;


-- S3
WITH customer_metrics AS (
 SELECT c.customer_id,MIN(i.invoice_date) first_purchase,COUNT(*) purchase_frequency,
 AVG(i.total) avg_basket_size,SUM(i.total) total_spending
 FROM customer c JOIN invoice i ON i.customer_id=c.customer_id GROUP BY c.customer_id)
SELECT CASE WHEN YEAR(first_purchase)=2017 THEN 'Long-term (2017)' ELSE 'Newer (2018)' END customer_segment,
 COUNT(*) customers,ROUND(AVG(purchase_frequency),2) avg_purchase_frequency,
 ROUND(AVG(avg_basket_size),2) avg_basket_size,ROUND(AVG(total_spending),2) avg_total_spending
FROM customer_metrics GROUP BY customer_segment ORDER BY customer_segment;;


-- S4
WITH pairs AS (
 SELECT il1.invoice_id,LEAST(t1.genre_id,t2.genre_id) g1, GREATEST(t1.genre_id,t2.genre_id) g2
 FROM invoice_line il1 JOIN invoice_line il2 ON il1.invoice_id=il2.invoice_id AND il1.track_id<il2.track_id
 JOIN track t1 ON t1.track_id=il1.track_id JOIN track t2 ON t2.track_id=il2.track_id)
SELECT g1n.name genre_1,g2n.name genre_2,COUNT(*) times_purchased_together
FROM pairs JOIN genre g1n ON g1n.genre_id=pairs.g1 JOIN genre g2n ON g2n.genre_id=pairs.g2
WHERE pairs.g1<>pairs.g2 GROUP BY g1n.name,g2n.name ORDER BY times_purchased_together DESC LIMIT 10;;


-- S5
WITH country_sales AS (
 SELECT c.country,COUNT(DISTINCT c.customer_id) customers,COUNT(i.invoice_id) purchases,
 ROUND(AVG(i.total),2) avg_basket_size,ROUND(SUM(i.total),2) total_sales
 FROM customer c JOIN invoice i ON i.customer_id=c.customer_id GROUP BY c.country),
last_purchase AS (SELECT c.customer_id,c.country,MAX(i.invoice_date) last_purchase FROM customer c LEFT JOIN invoice i ON i.customer_id=c.customer_id GROUP BY c.customer_id,c.country),
ref AS (SELECT MAX(invoice_date) ref_date FROM invoice), churn AS (
 SELECT country,SUM(CASE WHEN DATEDIFF(ref_date,last_purchase)>90 THEN 1 ELSE 0 END) churned,COUNT(*) customers
 FROM last_purchase CROSS JOIN ref GROUP BY country)
SELECT s.country,s.customers,s.purchases,s.avg_basket_size,s.total_sales,ch.churned,
ROUND(100.0*ch.churned/s.customers,2) churn_rate_pct
FROM country_sales s JOIN churn ch ON ch.country=s.country ORDER BY s.total_sales DESC;;


-- S6
WITH cm AS (
 SELECT c.customer_id,c.country,COUNT(i.invoice_id) purchase_frequency,ROUND(SUM(i.total),2) total_spending,ROUND(AVG(i.total),2) avg_basket_size
 FROM customer c JOIN invoice i ON i.customer_id=c.customer_id GROUP BY c.customer_id,c.country),
classified AS (SELECT *,CASE WHEN purchase_frequency<=5 AND total_spending<50 THEN 'Higher engagement risk' WHEN purchase_frequency<=8 OR total_spending<65 THEN 'Moderate engagement' ELSE 'Higher engagement' END risk_segment FROM cm)
SELECT risk_segment,COUNT(*) customers,ROUND(AVG(purchase_frequency),2) avg_purchase_frequency,
ROUND(AVG(total_spending),2) avg_total_spending,ROUND(AVG(avg_basket_size),2) avg_basket_size
FROM classified GROUP BY risk_segment ORDER BY CASE risk_segment WHEN 'Higher engagement risk' THEN 1 WHEN 'Moderate engagement' THEN 2 ELSE 3 END;;


-- S7
WITH cm AS (
 SELECT c.customer_id,c.country,MIN(i.invoice_date) first_purchase,MAX(i.invoice_date) last_purchase,
 DATEDIFF(MAX(i.invoice_date),MIN(i.invoice_date)) tenure_days,COUNT(i.invoice_id) purchase_frequency,
 ROUND(SUM(i.total),2) total_spending,ROUND(AVG(i.total),2) avg_basket_size
 FROM customer c JOIN invoice i ON i.customer_id=c.customer_id GROUP BY c.customer_id,c.country),
seg AS (SELECT *,CASE WHEN total_spending>=100 THEN 'High value' WHEN total_spending>=70 THEN 'Mid value' ELSE 'Low value' END clv_segment,
CASE WHEN DATEDIFF((SELECT MAX(invoice_date) FROM invoice),last_purchase)>90 THEN 1 ELSE 0 END inactive_90d FROM cm)
SELECT clv_segment,COUNT(*) customers,ROUND(AVG(tenure_days),0) avg_tenure_days,ROUND(AVG(purchase_frequency),2) avg_purchase_frequency,
ROUND(AVG(total_spending),2) avg_total_spending,ROUND(AVG(avg_basket_size),2) avg_basket_size,SUM(inactive_90d) inactive_90d
FROM seg GROUP BY clv_segment ORDER BY CASE clv_segment WHEN 'High value' THEN 1 WHEN 'Mid value' THEN 2 ELSE 3 END;;


-- S8
-- S8: Methodology only because the supplied Chinook schema has no campaign/discount/email-event table.
-- Recommended design: join campaign exposure events to customer_id and compare exposed vs control cohorts on acquisition, repeat rate, retention, order frequency and revenue, controlling for campaign period.



-- S9
-- S9: Business-first exploratory approach: data quality -> sales -> customer -> product -> geography -> retention -> recommendations.



-- S10
ALTER TABLE album ADD COLUMN ReleaseYear INTEGER;


-- S11
WITH customer_totals AS (
 SELECT i.customer_id,SUM(i.total) total_spent,SUM(il.quantity) tracks_purchased
 FROM invoice i JOIN invoice_line il ON il.invoice_id=i.invoice_id GROUP BY i.customer_id)
SELECT c.country,COUNT(*) number_of_customers,ROUND(AVG(ct.total_spent),2) avg_total_spent,
ROUND(AVG(ct.tracks_purchased),2) avg_tracks_per_customer
FROM customer c JOIN customer_totals ct ON ct.customer_id=c.customer_id GROUP BY c.country ORDER BY avg_total_spent DESC;;

