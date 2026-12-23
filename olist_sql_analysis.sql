-- create database olist_ecommerce;
use olist_ecommerce;

-- ===== DATA QUALITY CHECKS =====

-- Check 1: Order status mix

select order_status, count(*) as orders,
cast(count(*)*100.0/ sum(count(*)) over() as decimal(5,2)) as pct
from orders
group by order_status
order by orders desc;

-- FINDING: 96,478 of 99,441 orders (97.02%) are delivered; the rest are shipped, canceled,
-- unavailable, invoiced or still processing. Revenue analysis therefore uses delivered orders only.


-- Check 2: Date range

select min(order_purchase_timestamp) as first_order,
max(order_purchase_timestamp) as last_order
from orders;

-- FINDING: Orders span Sep 2016 to Oct 2018. 2016 has only a few orders, so trend analysis starts in Jan 2017.


-- Check 3: Orders with no items

select count(*) as orders_without_items
from orders o 
left join order_items i
on o.order_id = i.order_id
where i.order_id is null;

-- FINDING: 775 orders have no items. They never became real sales, so the delivered-only filter removes them.


-- Check 4: Duplicate review rows

select count(*) as total_reviews,
count(distinct order_id) as distinct_orders_reviewed
from reviews;

SELECT o.order_status, COUNT(*) AS orders_without_items
FROM orders o
LEFT JOIN order_items i ON o.order_id = i.order_id
WHERE i.order_id IS NULL
GROUP BY o.order_status
ORDER BY orders_without_items DESC;

-- FINDING: 99,224 reviews for 98,673 orders, so 551 orders have more than one review.
-- Joining reviews directly would count those orders twice.

-- Fix for Check 4: keep one review per order (the most recent one) using ROW_NUMBER()

create view reviews_clean as
select order_id, review_score, review_creation_date
from (
select order_id, review_score, review_creation_date,
row_number() over(partition by order_id order by review_creation_date desc, review_id) as rn
from reviews
) r
where rn = 1;

SELECT COUNT(*) AS rows_in_view, COUNT(DISTINCT order_id) AS distinct_orders
FROM reviews_clean;


-- ANALYSIS


-- Q1. How do monthly orders and revenue change over time?

with monthly as (
select datefromparts(year(o.order_purchase_timestamp), month(o.order_purchase_timestamp), 1) as order_month,
count(distinct o.order_id) as orders, sum(i.price) as revenue
from orders o
join order_items i on o.order_id = i.order_id
where o.order_status = 'delivered' and o.order_purchase_timestamp >= '2017-01-01'
group by datefromparts(year(o.order_purchase_timestamp), month(o.order_purchase_timestamp), 1)
)
select order_month, orders, cast(revenue as decimal(12,2)) as revenue,
cast((revenue - lag(revenue) over (order by order_month)) * 100.0
/lag(revenue) over (order by order_month) as decimal(8,2)) as mom_growth_pct
from monthly
order by order_month;

-- FINDING: Revenue grew from R$111.8K in Jan 2017 to R$987.8K in Nov 2017 (about 9x). Nov 2017 was the peak
-- (7,289 orders, +52.4% on Oct), followed by a 26.5% drop in Dec. Through 2018 revenue stayed in a
-- range of R$826K to R$978K a month, so growth levelled off. Aug 2018: R$838.6K (-3.4%).


-- Q2. Which product categories bring in the most revenue?

select top 10 p.product_category_name as category,
cast(sum(i.price) as decimal(12,2)) as revenue
from orders o
join order_items i on o.order_id = i.order_id
join products p on i.product_id = p.product_id
where o.order_status = 'delivered'
and o.order_purchase_timestamp >= '2017-01-01'
group by p.product_category_name
order by revenue desc;

-- FINDING: The top category, beleza_saude, brings R$1.23M, followed by relogios_presentes
-- (R$1.16M) and cama_mesa_banho (R$1.02M). The top 5 categories are about 40% of revenue and the
-- 10th category still brings R$0.47M, so no single category dominates.


-- Q3. What share of customers order more than once?

with per_customer as (
select c.customer_unique_id, count(distinct o.order_id) as orders
from orders o
join customers c on o.customer_id = c.customer_id
where.order_status = 'delivered'
group by c.customer_unique_id
)
select count(*) as customers,
sum (case when orders > 1 then 1 else 0 end) as repeat_customers,
cast(sum(case when orders > 1 then 1 else 0 end) * 100.0 / count(*)
as decimal(5,2)) as repeat_rate_pct
from per_customer;

-- FINDING: Of 93,358 customers, only 2,801 ordered more than once, a repeat rate of 3.00%.
-- Roughly 97 of every 100 customers buy once and never return.


-- Q4. Do late deliveries get lower review scores?

select case when o.order_delivered_customer_date <= o.order_estimated_delivery_date
then 'On time' else 'Late' end as delivery,
count(*) as orders,
cast(avg(cast(r.review_score as float)) as decimal(3,2)) as avg_review_score
from orders o
join reviews_clean r on o.order_id = r.order_id
where o.order_status = 'delivered'
and o.order_delivered_customer_date is not null
group by case when o.order_delivered_customer_date <= o.order_estimated_delivery_date
then 'On time' else 'Late' end;

-- FINDING: Late orders (7,661, about 8% of reviewed deliveries) average a 2.57 review score, against 4.29 for
-- the 88,163 on-time orders: a gap of 1.7 points.


-- Q5. Which states have the highest late-delivery rate?

select c.customer_state as state, count(*) as orders,
cast(sum(case when o.order_delivered_customer_date > o.order_estimated_delivery_date then 1 else 0 end)*100.0
/ count(*) as decimal (5,2)) as late_pct
from orders o
join customers c on o.customer_id = c.customer_id
where o.order_status = 'delivered'
and o.order_delivered_customer_date is not null
group by c.customer_state
having count(*) >= 500
order by late_pct desc;

-- FINDING: Late rates are highest in MA (19.67%), CE (15.32%) and BA (14.04%). RJ is also high at 13.47% and is
-- large (12,350 orders). Sao Paulo, the biggest state with 40,494 orders, is at 5.89%.
-- Recommendation: fix delivery performance in the high-late states first, then follow up with
-- first-time buyers to lift the 3% repeat rate.
