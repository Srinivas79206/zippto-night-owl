drop database if exists zippto_night_owl;
create database if not exists zippto_night_owl;
use zippto_night_owl;

-- cost_rider_by_hour
create table if not exists cost_rider_by_hour (
    hour int primary key,
    rider_cost_per_order decimal(10,2)
);

-- customers
create table if not exists customers (
    customer_id varchar(32) primary key,
    city varchar(64),
    signup_date date
);

-- experiment_assignment
create table if not exists experiment_assignment (
    customer_id varchar(32) primary key,
    experiment_group varchar(32),
    assigned_at date
);

-- riders
create table if not exists riders (
    rider_id varchar(32) primary key,
    city varchar(64)
);

-- stores
create table if not exists stores (
    store_id varchar(32) primary key,
    city varchar(64),
    night_enabled tinyint
);

-- orders
create table if not exists orders (
    order_id varchar(32),
    customer_id varchar(32),
    store_id varchar(32),
    rider_id varchar(32),
    city varchar(64),
    created_at datetime,
    source_system varchar(32),
    status varchar(32),
    gmv decimal(10,2),
    discount decimal(10,2),
    delivery_fee decimal(10,2),
    promo_code varchar(64),
    promised_time int null,
    delivered_time int null,
    is_test varchar(16)
);

-- cost_rider_by_hour
load data infile '/var/lib/mysql-files/cost_rider_by_hour.csv'
into table cost_rider_by_hour
character set utf8mb4
fields terminated by ','
optionally enclosed by '"'
lines terminated by '\n'
ignore 1 lines
(hour, @rider_cost_per_order)
set rider_cost_per_order = nullif(trim(replace(@rider_cost_per_order, '\r', '')), '');

-- customers
load data infile '/var/lib/mysql-files/customers.csv'
into table customers
character set utf8mb4
fields terminated by ','
optionally enclosed by '"'
lines terminated by '\n'
ignore 1 lines
(customer_id, @city, @signup_date)
set
    city        = trim(replace(@city, '\r', '')),
    signup_date = nullif(trim(replace(@signup_date, '\r', '')), '');

-- experiment_assignment
load data infile '/var/lib/mysql-files/experiment_assignment.csv'
into table experiment_assignment
character set utf8mb4
fields terminated by ','
optionally enclosed by '"'
lines terminated by '\n'
ignore 1 lines
(customer_id, @experiment_group, @assigned_at)
set
    experiment_group = trim(replace(@experiment_group, '\r', '')),
    assigned_at      = nullif(trim(replace(@assigned_at, '\r', '')), '');

-- riders
load data infile '/var/lib/mysql-files/riders.csv'
into table riders
character set utf8mb4
fields terminated by ','
optionally enclosed by '"'
lines terminated by '\n'
ignore 1 lines
(rider_id, @city)
set city = trim(replace(@city, '\r', ''));

-- stores
load data infile '/var/lib/mysql-files/stores.csv'
into table stores
character set utf8mb4
fields terminated by ','
optionally enclosed by '"'
lines terminated by '\n'
ignore 1 lines
(store_id, @city, @night_enabled)
set
    city          = trim(replace(@city, '\r', '')),
    night_enabled = case lower(trim(replace(@night_enabled, '\r', '')))
                        when 'true' then 1
                        when '1'    then 1
                        else 0
                    end;

-- orders
load data infile '/var/lib/mysql-files/orders.csv'
into table orders
character set utf8mb4
fields terminated by ','
optionally enclosed by '"'
lines terminated by '\n'
ignore 1 lines
(
    order_id, customer_id, store_id, rider_id, @city,
    @created_at, source_system, status,
    @gmv, @discount, @delivery_fee,
    promo_code,
    @promised_time, @delivered_time, @is_test
)
set
    city           = case
                         when lower(trim(@city)) in ('mumbai', 'bombay') then 'Mumbai'
                         when lower(trim(@city)) in ('bengaluru', 'bangalore', 'blr') then 'Bengaluru'
                         when lower(trim(@city)) in ('gurugram', 'gurgaon') then 'Gurugram'
                         when lower(trim(@city)) in ('hyderabad', 'hyd') then 'Hyderabad'
                         else trim(@city)
                     end,
    created_at     = case
                         when @created_at like '%Z'
                             then date_add(str_to_date(@created_at, '%Y-%m-%dT%H:%i:%sZ'), interval 330 minute)
                         else str_to_date(@created_at, '%Y-%m-%d %H:%i:%s')
                     end,
    gmv            = nullif(trim(replace(@gmv, '\r', '')), ''),
    discount       = nullif(trim(replace(@discount, '\r', '')), ''),
    delivery_fee   = nullif(trim(replace(@delivery_fee, '\r', '')), ''),
    promised_time  = nullif(trim(replace(@promised_time, '\r', '')), ''),
    delivered_time = nullif(trim(replace(@delivered_time, '\r', '')), ''),
    is_test        = trim(replace(@is_test, '\r', ''));

-- foreign keys (checks off: test orders use a customer that does not exist)
set foreign_key_checks = 0;

alter table orders
  add foreign key (customer_id) references customers (customer_id),
  add foreign key (store_id) references stores (store_id),
  add foreign key (rider_id) references riders (rider_id);

alter table experiment_assignment
  add foreign key (customer_id) references customers (customer_id);

set foreign_key_checks = 1;

create index idx_orders_order_id on orders (order_id);

-- orders_clean: one row per order without test orders, partitioned by date
create table orders_clean (
    order_id varchar(32) not null,
    customer_id varchar(32),
    store_id varchar(32),
    city varchar(64),
    created_at datetime not null,
    status varchar(32),
    gmv decimal(10,2),
    discount decimal(10,2),
    delivery_fee decimal(10,2),
    promised_time int,
    delivered_time int,
    period varchar(5),
    primary key (order_id, created_at),
    key idx_status_date (status, created_at),
    key idx_customer (customer_id)
)
partition by range columns (created_at) (
    partition p_before_launch values less than ('2026-09-28'),
    partition p_launch_month_1 values less than ('2026-10-26'),
    partition p_launch_month_2 values less than ('2026-11-23'),
    partition p_later values less than (maxvalue)
);

insert into orders_clean
select order_id,
       any_value(customer_id),
       any_value(store_id),
       any_value(city),
       any_value(created_at),
       any_value(status),
       any_value(gmv),
       any_value(discount),
       any_value(delivery_fee),
       any_value(promised_time),
       any_value(delivered_time),
       if(hour(any_value(created_at)) < 4, 'night', 'day')
from orders
where is_test = 'False'
group by order_id;

select count(*) as raw_rows from orders;
select count(*) as clean_orders from orders_clean;
show tables;
