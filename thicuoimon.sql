create database logistics;
use logistics;

create table shippers (
	dirver_id int primary key auto_increment,
    full_name varchar(100) not null,
    phone_number varchar(15) unique not null,
     license_type varchar(10)  not null,
     rating float check(rating between 0 and 5) default 5.0

);
create table vehicle_details (
	vehicle_id int primary key ,
    dirver_id int ,
    license_plate varchar(50) unique not null,
    vehicle_type enum ("Truck","Motorbike","Container") not null,
    max_payload int check(max_payload > 0),
    constraint fk_vehicle_details_dirver foreign key (dirver_id) references shippers(dirver_id)
);

create table shipments (
	shipment_id int primary key ,
    product_name varchar(100) not null,
    actual_weight float check(actual_weight > 0),
    shipment_value int  not null,
    shipment_status enum("In Transit","Delivered","Returned")
);
create table delivery_orders(
	order_id int primary key,
    shipment_id int,
    dirver_id int,
    vehicle_id int,
    assigned_time datetime default current_timestamp ,
    shipping_fee int not null,
    order_status enum("Pending","Processing","Finished","Cancelled"),
    constraint fk_delivery_orders_shipment foreign key (shipment_id) references shipments(shipment_id),
    constraint fk_delivery_orders_dirver foreign key (dirver_id) references shippers(dirver_id),
    constraint fk_delivery_orders_vehicle foreign key (vehicle_id) references vehicle_details(vehicle_id)
    
);
create table dilivery_log (
	log_id int primary key auto_increment,
    order_id int ,
    current_location varchar(255) not null,
    log_time datetime,
    note text,
    constraint fk_dilivery_log_order foreign key (order_id) references delivery_orders(order_id)
);
 insert into shippers(full_name,phone_number,license_type,rating)
 values("Nguyen Van An","0901234567","C",4.8),
("Tran Thi Binh","0912345678","A2",5.0),
("Le Hoang Nam","0983456789","FC",4.2),
("Pham Minh Duc","0354567890","B2",4.9),
("Hoang Quoc Viet","0775678901","C",4.7);
insert into vehicle_details(vehicle_id,dirver_id,license_plate,vehicle_type,max_payload)
values (101,1,"29C-123.45","Truck",3500),
(102,2,"59A-888.88","Motorbike",500),
(103,3,"15R-999.99","Container",32000),
(104,4,"30F-111.2","Truck",1500),
(105,5,"43C-444.55","Truck",5000);
insert into shipments(shipment_id,product_name,actual_weight,shipment_value,shipment_status)
values (5001, "Smart TV Samsung 55 inch",25.5,15000000,"In Transit"),
(5002, "Laptop Dell XPS",2.0,35000000,"Delivered"),
(5003, "May nén khí công nghiệp",450.0,120000000,"In Transit"),
(5004, "Thùng trái cây nhập khẩu",115.0,25000000,"Returned"),
(5005, "Máy giặt LG Inverter",70.0,95000000,"In Transit");

insert into delivery_orders(order_id,shipment_id,dirver_id,vehicle_id,assigned_time,shipping_fee,order_status)
values(9001,5001,1,101,"2024-05-20 08:00:00",2000000,"Processing"),
(9002,5002,2,102,"2024-05-20 09:30:00",3500000,"Finished"),
(9003,5003,3,103,"2024-05-20 10:15:00",2500000,"Processing"),
(9004,5004,4,105,"2024-05-21 07:00:00",1500000,"Finished"),
(9005,5005,5,104,"2024-05-21 08:45:00",2500000,"Pending");

insert into dilivery_log(log_id,order_id,current_location,log_time,note)
value (1,9001,"Kho tổng(Hà Nội)","2024-05-20 08:15:00","Rời kho"),
(2,9001,"Trạm thu phí Phú Lý","2024-05-20 10:00:00","Đang giao"),
(3,9002,"Quận 1,TP.HCM","2024-05-21 10:30:00","Đã đến điểm đích "),
(4,9003,"Cảng Hải Phòng","2024-05-21 11:00:00","Rời kho"),
(5,9004,"Kho hoàn hàng (Đà Nẵng)","2024-05-20 14:00:00","Đã nhập kho trả hàng");
-- 1.2.1
update delivery_orders d
join shipments s
on  d.shipment_id = s.shipment_id
set d.shipping_fee = d.shipping_fee*1.1 
where d.order_status = "Finished" 
and s.actual_weight > 100;
set SQL_SAFE_UPDATES = 0;

-- 1.2.2
delete from dilivery_log where log_time < "2024-05-21";

-- 2.1
select license_plate,vehicle_type,max_payload
from vehicle_details
where max_payload > 5000 or vehicle_type = "Container";

-- 2.2
select full_name,phone_number
from  shippers
where (rating between 4.5 and 5.0)
and phone_number like "090%";

-- 2.3
select *
from shipments
order by shipment_value desc
limit 2
offset 2;

-- 3.1
select s.full_name,sm.shipment_id,sm.product_name,d.shipping_fee,date(d.assigned_time)
from shippers s
join delivery_orders d
on s.dirver_id = d.dirver_id
join shipments sm
on sm.shipment_id = d.shipment_id;

select s.full_name,sum(d.shipping_fee)
from delivery_orders d
join shippers s
on d.dirver_id =s.dirver_id
group by d.dirver_id
having sum(d.shipping_fee) > 3000000;

-- 4.1
create index idx_shipment_status_value on
shipments(shipment_status,shipment_value);

-- 4.2
create or replace view vw_driver_performance as
select s.full_name,count(d.order_id),sum(d.shipping_fee)
from shippers s
join delivery_orders d
where d.order_status = "Cancelled"
group by s.dirver_id;

select *
from vw_driver_performance;

-- 5.1
drop trigger trg_after_delivery_finish;
DELIMITER //
create trigger trg_after_delivery_finish
after update 
on delivery_orders
for each row
begin
	if new.order_status = "Finished" then
		insert into dilivery_log(log_id,order_id,current_location,log_time,note)
        value (5,9005,"Destination Point",now(),"Delivery Completed Successfully");
    end if;
end//
DELIMITER ;
update delivery_orders set order_status = "Finished" where order_id = 9001;

-- 5.2
DELIMITER //
create trigger trg_update_driver_rating
after update 
on delivery_orders
for each row
begin
	if new.order_status = "Finished" then
		update shippers set rating = rating +0.1 where shipment_id = new.shipment_id;
    end if;
end//
DELIMITER ;


DELIMITER //
create procedure sp_check_payload_status(in order_id int ,out message varchar(100))
begin 
	declare v_actual_weight float;
    declare v_max_payload int;
    
end//
DELIMITER ;





