create database Loresowhat;
show databases;
use Loresowhat;
Select * from user_events;
Select distinct(event_type) from user_events;
-#--define different funnel stages---#
WITH funnel_stage AS (
    SELECT 
        COUNT(DISTINCT CASE WHEN event_type = 'page_view' THEN user_id END) AS views,
        COUNT(DISTINCT CASE WHEN event_type = 'add_to_cart' THEN user_id END) AS add_to_cart,
        COUNT(DISTINCT CASE WHEN event_type = 'checkout_start' THEN user_id END) AS checkout,
        COUNT(DISTINCT CASE WHEN event_type = 'payment_info' THEN user_id END) AS payment,
        COUNT(DISTINCT CASE WHEN event_type = 'purchase' THEN user_id END) AS stage5_purchase
    FROM user_events
    -- In MySQL, DATE_SUB returns a date; wrapped in TIMESTAMP if event_date is a datetime/timestamp type
    WHERE event_date >= DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY)
)
SELECT 
views,add_to_cart,
Round(
add_to_cart*100/views) as view_to_cart,
Round(checkout*100/add_to_cart) as checkout_to_cart,
Round(payment*100/checkout) as checkout_to_payment,
Round(stage5_purchase*100/payment) as payment_to_purchase

FROM funnel_stage;


## Funnel by Source##
with Funnel_source AS (
	SELECT 
    traffic_source,
        COUNT(DISTINCT CASE WHEN event_type = 'page_view' THEN user_id END) AS views,
        COUNT(DISTINCT CASE WHEN event_type = 'add_to_cart' THEN user_id END) AS carts,
        COUNT(DISTINCT CASE WHEN event_type = 'purchase' THEN user_id END) AS purchases
    FROM user_events
    -- In MySQL, DATE_SUB returns a date; wrapped in TIMESTAMP if event_date is a datetime/timestamp type
    WHERE event_date >= DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY)
    group by traffic_source
)
Select traffic_source,
views,carts, purchases,
Round(carts*100/views) as cart_Conversion_rate,
round(purchases*100/carts) as puchase_conversion,
round(purchases*100/views) as view_to_purhase
from Funnel_source;


## Time Conversion analysis##
with Time_conversion AS (
	SELECT 
	user_id,
        MIN( CASE WHEN event_type = 'page_view' THEN event_date END) AS view_time,
        min( CASE WHEN event_type = 'add_to_cart' THEN event_date END) AS cart_time,
        min( CASE WHEN event_type = 'purchase' THEN event_date END) AS purchase_time
    FROM user_events
    -- In MySQL, DATE_SUB returns a date; wrapped in TIMESTAMP if event_date is a datetime/timestamp type
    WHERE event_date >= DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY)
    group by user_id
    having min( CASE WHEN event_type = 'purchase' THEN user_id END) is not null
)
SELECT 
    COUNT(*) AS total_conversions,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, view_time, cart_time)), 2) AS avg_view_to_cart,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, cart_time, purchase_time)), 2) AS avg_cart_to_purchase,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, view_time, purchase_time)), 2) AS total_journey_avg
FROM Time_conversion;


## revenue analyze
WITH CTE AS(
select
 COUNT(DISTINCT CASE WHEN event_type='page_view' Then user_id END) AS Total_visitors,
 COUNT(DISTINCT CASE WHEN event_type='purchase' Then user_id END) AS Total_buyers,
 Sum(case when event_type='purchase' Then amount END) as Total_revenue,
 count(case when event_type='purchase' Then 1 END) as Total_orders
from user_events
WHERE event_date >= DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY)
  
 )
 select
 Total_visitors,Total_buyers,Total_revenue,
 Total_revenue / Total_orders as Avg_order_value,
 Total_revenue / Total_visitors as Avg_Revenue_visitors,
 Total_revenue / Total_buyers as Avg_revenue_buyers
 From CTE;