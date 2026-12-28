CREATE DATABASE btc2
GO
USE btc2
GO

-- Dimensions (phi chuẩn hóa, nối trực tiếp Fact)
CREATE TABLE DIM_DATE (
    date_key     INT PRIMARY KEY,          -- YYYYMMDD
    full_date    DATE NOT NULL,
    day_num      TINYINT NOT NULL,
    month_num    TINYINT NOT NULL,
    quarter_num  TINYINT NOT NULL,
    year_num     SMALLINT NOT NULL
);

CREATE TABLE DIM_TIME (
    time_key     INT PRIMARY KEY,          -- HHMMSS hoặc surrogate int
    hour_num     TINYINT NOT NULL,
    minute_num   TINYINT NOT NULL,
    shift_name   NVARCHAR(30)
);

CREATE TABLE DIM_PRODUCT (
    product_key   INT IDENTITY(1,1) PRIMARY KEY,
    product_id    VARCHAR(30) NOT NULL,
    product_name  NVARCHAR(150) NOT NULL,
    category_name NVARCHAR(80),
    unit_price    DECIMAL(14,2) NOT NULL
);

CREATE TABLE DIM_CUSTOMER (
    customer_key  INT IDENTITY(1,1) PRIMARY KEY,
    customer_id   VARCHAR(30) NOT NULL,
    full_name     NVARCHAR(120) NOT NULL,
    age           TINYINT,
    address       NVARCHAR(250),
    city          NVARCHAR(80),
    region        NVARCHAR(80)
);

CREATE TABLE DIM_STORE (
    store_key     INT IDENTITY(1,1) PRIMARY KEY,
    store_id      VARCHAR(30) NOT NULL,
    store_name    NVARCHAR(150) NOT NULL,
    address       NVARCHAR(250),
    district      NVARCHAR(80),
    city          NVARCHAR(80),
    region        NVARCHAR(80),
    country       NVARCHAR(80)
);

CREATE TABLE DIM_EMPLOYEE (
    employee_key  INT IDENTITY(1,1) PRIMARY KEY,
    employee_id   VARCHAR(30) NOT NULL,
    full_name     NVARCHAR(120) NOT NULL,
    role_name     NVARCHAR(80)
);

-- Fact trung tâm
CREATE TABLE FACT_SALES (
    sales_key       BIGINT IDENTITY(1,1) PRIMARY KEY,
    date_key        INT NOT NULL REFERENCES DIM_DATE(date_key),
    time_key        INT NOT NULL REFERENCES DIM_TIME(time_key),
    product_key     INT NOT NULL REFERENCES DIM_PRODUCT(product_key),
    customer_key    INT NOT NULL REFERENCES DIM_CUSTOMER(customer_key),
    store_key       INT NOT NULL REFERENCES DIM_STORE(store_key),
    employee_key    INT NOT NULL REFERENCES DIM_EMPLOYEE(employee_key),
    quantity_sold   INT NOT NULL,
    sales_amount    DECIMAL(14,2) NOT NULL,
    discount_amount DECIMAL(14,2) NOT NULL DEFAULT 0
);
--
INSERT INTO DIM_DATE VALUES (20261110, '2026-11-10', 10, 11, 4, 2026);
INSERT INTO DIM_TIME VALUES (193000, 19, 30, N'Ca tối');
INSERT INTO DIM_PRODUCT VALUES ('P01', N'Áo sơ mi nam', N'Thời trang', 450000);
INSERT INTO DIM_CUSTOMER VALUES ('C01', N'Nguyễn Minh Anh', 26, N'12 Lê Lợi', N'Hà Nội', N'Miền Bắc');
INSERT INTO DIM_STORE VALUES ('S001', N'ABC Cầu Giấy', N'100 Cầu Giấy', N'Cầu Giấy', N'Hà Nội', N'Miền Bắc', N'Việt Nam');
INSERT INTO DIM_EMPLOYEE VALUES ('E01', N'Trần Quốc Bảo', N'Nhân viên bán hàng');

INSERT INTO FACT_SALES (date_key, time_key, product_key, customer_key, store_key, employee_key, quantity_sold, sales_amount, discount_amount)
VALUES (20261110, 193000, 1, 1, 1, 1, 2, 900000, 50000);

-- Kiểm tra Roll-up doanh thu thuần theo cửa hàng
SELECT
    s.store_name,
    SUM(f.quantity_sold) AS total_units,
    SUM(f.sales_amount - f.discount_amount) AS net_revenue
FROM FACT_SALES f
JOIN DIM_STORE s ON f.store_key = s.store_key
GROUP BY s.store_name;

--
CREATE TABLE DIM_COUNTRY (
    country_key  INT IDENTITY(1,1) PRIMARY KEY,
    country_name NVARCHAR(80) NOT NULL UNIQUE
);

CREATE TABLE DIM_REGION (
    region_key   INT IDENTITY(1,1) PRIMARY KEY,
    country_key  INT NOT NULL REFERENCES DIM_COUNTRY(country_key),
    region_name  NVARCHAR(80) NOT NULL
);

CREATE TABLE DIM_CITY (
    city_key     INT IDENTITY(1,1) PRIMARY KEY,
    region_key   INT NOT NULL REFERENCES DIM_REGION(region_key),
    city_name    NVARCHAR(80) NOT NULL
);

CREATE TABLE DIM_DISTRICT (
    district_key  INT IDENTITY(1,1) PRIMARY KEY,
    city_key      INT NOT NULL REFERENCES DIM_CITY(city_key),
    district_name NVARCHAR(80) NOT NULL
);

CREATE TABLE DIM_STORE_SNOW (
    store_key    INT IDENTITY(1,1) PRIMARY KEY,
    store_id     VARCHAR(30) NOT NULL,
    store_name   NVARCHAR(150) NOT NULL,
    address      NVARCHAR(250),
    district_key INT NOT NULL REFERENCES DIM_DISTRICT(district_key)
);
--
INSERT INTO DIM_COUNTRY (country_name)
SELECT DISTINCT country FROM DIM_STORE;

INSERT INTO DIM_REGION (country_key, region_name)
SELECT DISTINCT co.country_key, s.region
FROM DIM_STORE s
JOIN DIM_COUNTRY co ON s.country = co.country_name;

INSERT INTO DIM_CITY (region_key, city_name)
SELECT DISTINCT re.region_key, s.city
FROM DIM_STORE s
JOIN DIM_COUNTRY co ON s.country = co.country_name
JOIN DIM_REGION re  ON s.region = re.region_name AND re.country_key = co.country_key;

INSERT INTO DIM_DISTRICT (city_key, district_name)
SELECT DISTINCT ci.city_key, s.district
FROM DIM_STORE s
JOIN DIM_COUNTRY co ON s.country = co.country_name
JOIN DIM_REGION re  ON s.region = re.region_name AND re.country_key = co.country_key
JOIN DIM_CITY ci    ON s.city = ci.city_name AND ci.region_key = re.region_key;

INSERT INTO DIM_STORE_SNOW (store_id, store_name, address, district_key)
SELECT s.store_id, s.store_name, s.address, di.district_key
FROM DIM_STORE s
JOIN DIM_COUNTRY co  ON s.country = co.country_name
JOIN DIM_REGION re   ON s.region = re.region_name AND re.country_key = co.country_key
JOIN DIM_CITY ci     ON s.city = ci.city_name AND ci.region_key = re.region_key
JOIN DIM_DISTRICT di ON s.district = di.district_name AND di.city_key = ci.city_key;

--
CREATE TABLE DIM_SUPPLIER (
    supplier_key  INT IDENTITY(1,1) PRIMARY KEY,
    supplier_id   VARCHAR(30) NOT NULL,
    supplier_name NVARCHAR(150) NOT NULL
);

CREATE TABLE DIM_PROCUREMENT_TYPE (
    proc_type_key INT IDENTITY(1,1) PRIMARY KEY,
    type_name     NVARCHAR(80) NOT NULL
);

CREATE TABLE PURCHASE_FACT (
    purchase_key  BIGINT IDENTITY(1,1) PRIMARY KEY,
    date_key      INT NOT NULL REFERENCES DIM_DATE(date_key),
    product_key   INT NOT NULL REFERENCES DIM_PRODUCT(product_key),
    supplier_key  INT NOT NULL REFERENCES DIM_SUPPLIER(supplier_key),
    proc_type_key INT NOT NULL REFERENCES DIM_PROCUREMENT_TYPE(proc_type_key),
    ordered_qty   INT NOT NULL,
    purchase_cost DECIMAL(14,2) NOT NULL
);

CREATE TABLE INVENTORY_FACT (
    inventory_key      BIGINT IDENTITY(1,1) PRIMARY KEY,
    date_key           INT NOT NULL REFERENCES DIM_DATE(date_key),
    product_key        INT NOT NULL REFERENCES DIM_PRODUCT(product_key),
    store_key          INT NOT NULL REFERENCES DIM_STORE(store_key),
    ending_stock_qty   INT NOT NULL,        -- Semi-additive (snapshot cuối kỳ)
    stock_value        DECIMAL(14,2) NOT NULL
);

-- Truy vấn cross-fact: Đối chiếu bán hàng vs tồn kho theo sản phẩm & ngày
SELECT
    p.product_name,
    d.full_date,
    ISNULL(SUM(s.quantity_sold), 0) AS total_sold,
    MAX(i.ending_stock_qty)         AS ending_stock
FROM DIM_PRODUCT p
JOIN DIM_DATE d ON d.date_key = 20261110
LEFT JOIN FACT_SALES s
       ON s.product_key = p.product_key AND s.date_key = d.date_key
LEFT JOIN INVENTORY_FACT i
       ON i.product_key = p.product_key AND i.date_key = d.date_key
GROUP BY p.product_name, d.full_date;
