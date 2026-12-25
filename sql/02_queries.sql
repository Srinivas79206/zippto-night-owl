use zippto_night_owl;

-- q1. After cleaning, we have 316,981 delivered orders across all 16 weeks.
select count(*) as delivered_orders
from orders_clean
where status = 'DELIVERED';

-- q2. Since launch, Bengaluru leads with about Rs 3.21 crore in net GMV, followed by Mumbai (2.92), Gurugram (1.70) and Hyderabad (1.68).
select o.city, sum(o.gmv + coalesce(r.gmv, 0)) as net_gmv
from orders_clean o
left join orders_clean r
  on r.order_id = concat(o.order_id, '-R') and r.status = 'REFUNDED'
where o.status = 'DELIVERED' and o.created_at >= '2026-09-28'
group by o.city
order by net_gmv desc;

-- q3. About 16.89% of orders since launch were placed at night.
select round(100 * avg(period = 'night'), 2) as night_share_pct
from orders_clean
where status = 'DELIVERED' and created_at >= '2026-09-28';

-- q4. A night order averages Rs 475.08, which is about Rs 100 less than a day order at Rs 575.30.
select period, round(avg(gmv), 2) as aov
from orders_clean
where status = 'DELIVERED' and created_at >= '2026-09-28'
group by period;

-- q5. Night deliveries are on time 80.31% of the time, compared with 66.58% during the day.
select period, round(100 * avg(delivered_time <= promised_time), 2) as on_time_pct
from orders_clean
where status = 'DELIVERED' and created_at >= '2026-09-28'
group by period;

-- q6. We lose Rs 21.52 on each night order, while each day order earns Rs 97.17.
with s as (
    select o.customer_id, o.city, o.period,
           0.22 * (o.gmv - o.discount) + o.delivery_fee
           - c.rider_cost_per_order - 7 as cm
    from orders_clean o
    join cost_rider_by_hour c on c.hour = hour(o.created_at)
    where o.status = 'DELIVERED' and o.created_at >= '2026-09-28'
)
select period,
       round((sum(cm) - if(period = 'night', 16 * 56 * 2300, 0)) / count(*), 2) as cm_per_order
from s
group by period;

-- q7. Hyderabad is the worst city at night, losing Rs 52.14 on every night order.
with s as (
    select o.customer_id, o.city, o.period,
           0.22 * (o.gmv - o.discount) + o.delivery_fee
           - c.rider_cost_per_order - 7 as cm
    from orders_clean o
    join cost_rider_by_hour c on c.hour = hour(o.created_at)
    where o.status = 'DELIVERED' and o.created_at >= '2026-09-28'
)
select city,
       round((sum(cm) - 4 * 56 * 2300) / count(*), 2) as night_cm_per_order
from s
where period = 'night'
group by city
order by night_cm_per_order;

-- q8. Of the customers who ordered at night, 85.72% came back and did it at least twice.
select round(100 * avg(n >= 2), 2) as repeat_pct
from (
    select customer_id, count(*) as n
    from orders_clean
    where status = 'DELIVERED' and period = 'night' and created_at >= '2026-09-28'
    group by customer_id
) t;

-- q9. Refunds are higher at night, at 2.72% of GMV against 1.81% in the day.
select o.period,
       round(100 * -sum(coalesce(r.gmv, 0)) / sum(o.gmv), 2) as refund_pct
from orders_clean o
left join orders_clean r
  on r.order_id = concat(o.order_id, '-R') and r.status = 'REFUNDED'
where o.status = 'DELIVERED' and o.created_at >= '2026-09-28'
group by o.period;

-- q10. I removed 3,702 duplicate order rows.
select count(*) - count(distinct order_id) as duplicate_rows
from orders;

-- q11. 102,224 raw rows were stamped in UTC, all of them from the legacy POS system.
select count(*) as utc_rows
from orders
where source_system = 'legacy_pos';

-- q12. Free delivery users placed 0.747 night orders each against 0.650 for control, a lift of 14.85%.
select e.experiment_group,
       count(o.order_id) / count(distinct e.customer_id) as night_orders_per_user
from experiment_assignment e
left join orders_clean o
  on o.customer_id = e.customer_id and o.status = 'DELIVERED'
 and o.period = 'night' and o.created_at >= '2026-09-28'
group by e.experiment_group;
