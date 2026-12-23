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