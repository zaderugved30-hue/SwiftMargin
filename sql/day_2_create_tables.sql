BEGIN;

-- 1. Product master table

CREATE TABLE raw.products (
    product_id TEXT PRIMARY KEY,
    product_name TEXT NOT NULL,
    category TEXT NOT NULL,
    unit_price NUMERIC(12,2) NOT NULL CHECK (unit_price >= 0),
    unit_cost NUMERIC(12,2) NOT NULL CHECK (unit_cost >= 0)
);

-- 2. Daily store operations

CREATE TABLE raw.store_days (
    store_id TEXT NOT NULL,
    business_date DATE NOT NULL,
    is_open BOOLEAN NOT NULL,
    fixed_cost NUMERIC(12,2) NOT NULL CHECK (fixed_cost >= 0),

    PRIMARY KEY (store_id, business_date),

    FOREIGN KEY (store_id)
        REFERENCES raw.stores(store_id)
);

-- 3. Delivered orders

CREATE TABLE raw.orders (
    order_id INTEGER PRIMARY KEY,
    store_id TEXT NOT NULL,
    business_date DATE NOT NULL,
    discount NUMERIC(12,2) NOT NULL CHECK (discount >= 0),
    delivery_fee NUMERIC(12,2) NOT NULL CHECK (delivery_fee >= 0),
    delivery_cost NUMERIC(12,2) NOT NULL CHECK (delivery_cost >= 0),
    packing_cost NUMERIC(12,2) NOT NULL CHECK (packing_cost >= 0),
    distance_km NUMERIC(5,1) NOT NULL CHECK (distance_km >= 0),

    FOREIGN KEY (store_id, business_date)
        REFERENCES raw.store_days(store_id, business_date)
);

-- 4. Individual products within orders

CREATE TABLE raw.order_items (
    order_id INTEGER NOT NULL,
    product_id TEXT NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),

    PRIMARY KEY (order_id, product_id),

    FOREIGN KEY (order_id)
        REFERENCES raw.orders(order_id),

    FOREIGN KEY (product_id)
        REFERENCES raw.products(product_id)
);

-- 5. Inventory wastage

CREATE TABLE raw.wastage (
    store_id TEXT NOT NULL,
    business_date DATE NOT NULL,
    product_id TEXT NOT NULL,
    units_wasted INTEGER NOT NULL CHECK (units_wasted > 0),

    PRIMARY KEY (store_id, business_date, product_id),

    FOREIGN KEY (store_id, business_date)
        REFERENCES raw.store_days(store_id, business_date),

    FOREIGN KEY (product_id)
        REFERENCES raw.products(product_id)
);

COMMIT;