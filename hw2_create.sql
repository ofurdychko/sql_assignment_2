CREATE DATABASE P_hw2;
USE P_hw2;

CREATE TABLE customers (
  customer_id   BIGINT PRIMARY KEY,
  full_name     VARCHAR(100),
  email         VARCHAR(120),
  country       CHAR(2),
  signup_date   DATE
) ENGINE=InnoDB;

CREATE TABLE orders (
  order_id      BIGINT PRIMARY KEY,
  customer_id   BIGINT NOT NULL,
  order_date    DATE,
  status        ENUM('pending','processing','shipped','delivered','returned','cancelled'),
  total_amount  DECIMAL(10,2),
  KEY (customer_id),
  KEY (order_date),
  CONSTRAINT fk_orders_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
) ENGINE=InnoDB;

CREATE TABLE order_items (
  order_item_id BIGINT PRIMARY KEY,
  order_id      BIGINT NOT NULL,
  product_id    BIGINT,
  quantity      INT,
  unit_price    DECIMAL(10,2),
  discount      DECIMAL(4,2),
  product_name  VARCHAR(120),
  brand         VARCHAR(50),
  category      VARCHAR(50),
  KEY (order_id),
  KEY (brand),
  KEY (category),
  CONSTRAINT fk_oi_order
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
) ENGINE=InnoDB;