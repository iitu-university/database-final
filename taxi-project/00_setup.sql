-- Taxi Service Database / Part 0
-- In pgAdmin, create an empty database named taxi_project.
-- Open its Query Tool, load this file and execute the entire script once (F5).
-- Expected result: 14 public tables, each with 3 sample rows.
-- The sample rows are test data from the course project.

BEGIN;
SET LOCAL search_path TO public;

CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    phone VARCHAR(20) NOT NULL UNIQUE,
    email VARCHAR(100) UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO customers
(first_name, last_name, phone, email, created_at)
VALUES
('Artem', 'Alexeyenko', '+77010000001', 'artem@example.com', '2026-09-01 09:00:00'),
('Ivan', 'Petrov', '+77010000002', 'ivan@example.com', '2026-09-01 10:00:00'),
('Anna', 'Sidorova', '+77010000003', 'anna@example.com', '2026-09-02 11:30:00');

CREATE TABLE drivers (
    driver_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    phone VARCHAR(20) NOT NULL UNIQUE,
    license_number VARCHAR(30) NOT NULL UNIQUE,
    status VARCHAR(20) NOT NULL
        CHECK (status IN ('available', 'busy', 'offline', 'suspended')),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO drivers
(first_name, last_name, phone, license_number, status, created_at)
VALUES
('Sergey', 'Ivanov', '+77020000001', 'KZ12345678', 'available', '2026-08-20 08:00:00'),
('Dmitry', 'Kim', '+77020000002', 'KZ23456789', 'busy', '2026-08-21 09:00:00'),
('Marat', 'Akhmetov', '+77020000003', 'KZ34567890', 'available', '2026-08-22 10:00:00');

CREATE TABLE vehicle_types (
    vehicle_type_id SERIAL PRIMARY KEY,
    name VARCHAR(30) NOT NULL UNIQUE,
    description VARCHAR(255)
);

INSERT INTO vehicle_types
(name, description)
VALUES
('Economy', 'Standard affordable taxi'),
('Comfort', 'Comfortable mid-range taxi'),
('Business', 'Premium business-class taxi');

CREATE TABLE vehicles (
    vehicle_id SERIAL PRIMARY KEY,
    vehicle_type_id INT NOT NULL,
    brand VARCHAR(50) NOT NULL,
    model VARCHAR(50) NOT NULL,
    license_plate VARCHAR(20) NOT NULL UNIQUE,
    production_year INT NOT NULL
        CHECK (production_year >= 1990),
    color VARCHAR(30),
    status VARCHAR(20) NOT NULL
        CHECK (status IN ('active', 'maintenance', 'inactive')),
    FOREIGN KEY (vehicle_type_id)
        REFERENCES vehicle_types(vehicle_type_id)
);

INSERT INTO vehicles
(vehicle_type_id, brand, model, license_plate, production_year, color, status)
VALUES
(1, 'Toyota', 'Camry', '123ABC01', 2020, 'White', 'active'),
(2, 'Hyundai', 'Sonata', '456DEF02', 2021, 'Black', 'active'),
(3, 'Mercedes-Benz', 'E-Class', '789GHI03', 2022, 'Silver', 'active');

CREATE TABLE driver_vehicle (
    driver_id INT NOT NULL,
    vehicle_id INT NOT NULL,
    assigned_from TIMESTAMP NOT NULL,
    assigned_to TIMESTAMP,
    PRIMARY KEY (
        driver_id,
        vehicle_id,
        assigned_from
    ),
    FOREIGN KEY (driver_id)
        REFERENCES drivers(driver_id),
    FOREIGN KEY (vehicle_id)
        REFERENCES vehicles(vehicle_id),
    CHECK (
        assigned_to IS NULL
        OR assigned_to > assigned_from
    )
);

INSERT INTO driver_vehicle
(driver_id, vehicle_id, assigned_from, assigned_to)
VALUES
(1, 1, '2026-08-20 08:00:00', NULL),
(2, 2, '2026-08-21 09:00:00', NULL),
(3, 3, '2026-08-22 10:00:00', NULL);

CREATE TABLE addresses (
    address_id SERIAL PRIMARY KEY,
    city VARCHAR(100) NOT NULL,
    street VARCHAR(100) NOT NULL,
    building VARCHAR(20) NOT NULL,
    apartment VARCHAR(20),
    latitude DECIMAL(9,6),
    longitude DECIMAL(9,6)
);

INSERT INTO addresses
(city, street, building, apartment, latitude, longitude)
VALUES
('Almaty', 'Dostyk Avenue', '40', NULL, 43.238949, 76.889709),
('Almaty', 'Abay Avenue', '10', '25', 43.238100, 76.945000),
('Almaty', 'Satpayev Street', '22', NULL, 43.237500, 76.925000);

CREATE TABLE order_statuses (
    status_id SERIAL PRIMARY KEY,
    name VARCHAR(30) NOT NULL UNIQUE,
    description VARCHAR(255)
);

INSERT INTO order_statuses
(name, description)
VALUES
('pending', 'Order is waiting for a driver'),
('in_progress', 'Trip is currently in progress'),
('completed', 'Trip has been completed');

CREATE TABLE tariffs (
    tariff_id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE,
    base_fare DECIMAL(10,2) NOT NULL
        CHECK (base_fare >= 0),
    price_per_km DECIMAL(10,2) NOT NULL
        CHECK (price_per_km >= 0),
    price_per_minute DECIMAL(10,2) NOT NULL
        CHECK (price_per_minute >= 0),
    minimum_fare DECIMAL(10,2) NOT NULL
        CHECK (minimum_fare >= 0)
);

INSERT INTO tariffs
(name, base_fare, price_per_km, price_per_minute, minimum_fare)
VALUES
('Economy', 500.00, 80.00, 20.00, 700.00),
('Comfort', 700.00, 110.00, 30.00, 1000.00),
('Business', 1000.00, 160.00, 45.00, 1500.00);

CREATE TABLE promocodes (
    promocode_id SERIAL PRIMARY KEY,
    code VARCHAR(30) NOT NULL UNIQUE,
    discount_type VARCHAR(20) NOT NULL
        CHECK (discount_type IN ('percentage', 'fixed')),
    discount_value DECIMAL(10,2) NOT NULL
        CHECK (discount_value > 0),
    valid_from DATE NOT NULL,
    valid_until DATE NOT NULL,
    max_uses INT
        CHECK (max_uses IS NULL OR max_uses > 0),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    CHECK (valid_until >= valid_from)
);

INSERT INTO promocodes
(code, discount_type, discount_value, valid_from, valid_until, max_uses, is_active)
VALUES
('WELCOME10', 'percentage', 10.00, '2026-09-01', '2026-12-31', 1000, TRUE),
('TAXI500', 'fixed', 500.00, '2026-09-01', '2026-10-31', 500, TRUE),
('AUTUMN20', 'percentage', 20.00, '2026-09-01', '2026-11-30', 300, TRUE);

CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INT NOT NULL,
    pickup_address_id INT NOT NULL,
    destination_address_id INT NOT NULL,
    status_id INT NOT NULL,
    tariff_id INT NOT NULL,
    promocode_id INT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    scheduled_at TIMESTAMP,
    FOREIGN KEY (customer_id)
        REFERENCES customers(customer_id),
    FOREIGN KEY (pickup_address_id)
        REFERENCES addresses(address_id),
    FOREIGN KEY (destination_address_id)
        REFERENCES addresses(address_id),
    FOREIGN KEY (status_id)
        REFERENCES order_statuses(status_id),
    FOREIGN KEY (tariff_id)
        REFERENCES tariffs(tariff_id),
    FOREIGN KEY (promocode_id)
        REFERENCES promocodes(promocode_id),
    CHECK (pickup_address_id <> destination_address_id)
);

INSERT INTO orders
(
    customer_id,
    pickup_address_id,
    destination_address_id,
    status_id,
    tariff_id,
    promocode_id,
    created_at,
    scheduled_at
)
VALUES
(1, 1, 2, 3, 1, 1, '2026-09-02 12:00:00', NULL),
(2, 2, 3, 3, 2, NULL, '2026-09-02 13:30:00', NULL),
(3, 3, 1, 2, 3, 2, '2026-09-03 09:15:00', NULL);

CREATE TABLE trips (
    trip_id SERIAL PRIMARY KEY,
    order_id INT NOT NULL UNIQUE,
    driver_id INT NOT NULL,
    vehicle_id INT NOT NULL,
    start_time TIMESTAMP NOT NULL,
    end_time TIMESTAMP,
    distance_km DECIMAL(8,2)
        CHECK (distance_km IS NULL OR distance_km >= 0),
    final_fare DECIMAL(10,2) NOT NULL
        CHECK (final_fare >= 0),
    FOREIGN KEY (order_id)
        REFERENCES orders(order_id),
    FOREIGN KEY (driver_id)
        REFERENCES drivers(driver_id),
    FOREIGN KEY (vehicle_id)
        REFERENCES vehicles(vehicle_id),
    CHECK (
        end_time IS NULL
        OR end_time >= start_time
    )
);

INSERT INTO trips
(
    order_id,
    driver_id,
    vehicle_id,
    start_time,
    end_time,
    distance_km,
    final_fare
)
VALUES
(1, 1, 1, '2026-09-02 12:05:00', '2026-09-02 12:25:00', 7.50, 800.00),
(2, 2, 2, '2026-09-02 13:35:00', '2026-09-02 14:00:00', 10.20, 1250.00),
(3, 3, 3, '2026-09-03 09:20:00', NULL, 5.80, 1500.00);

CREATE TABLE payment_methods (
    payment_method_id SERIAL PRIMARY KEY,
    name VARCHAR(30) NOT NULL UNIQUE,
    description VARCHAR(255)
);

INSERT INTO payment_methods
(name, description)
VALUES
('Cash', 'Payment in cash'),
('Bank Card', 'Payment using a bank card'),
('Online Payment', 'Payment through an online payment service');

CREATE TABLE payments (
    payment_id SERIAL PRIMARY KEY,
    trip_id INT NOT NULL UNIQUE,
    payment_method_id INT NOT NULL,
    amount DECIMAL(10,2) NOT NULL
        CHECK (amount >= 0),
    payment_date TIMESTAMP NOT NULL,
    status VARCHAR(20) NOT NULL
        CHECK (
            status IN (
                'pending',
                'completed',
                'failed',
                'refunded'
            )
        ),
    transaction_reference VARCHAR(100) UNIQUE,
    FOREIGN KEY (trip_id)
        REFERENCES trips(trip_id),
    FOREIGN KEY (payment_method_id)
        REFERENCES payment_methods(payment_method_id)
);

INSERT INTO payments
(
    trip_id,
    payment_method_id,
    amount,
    payment_date,
    status,
    transaction_reference
)
VALUES
(1, 1, 800.00, '2026-09-02 12:26:00', 'completed', 'CASH-000001'),
(2, 2, 1250.00, '2026-09-02 14:01:00', 'completed', 'CARD-000002'),
(3, 3, 1500.00, '2026-09-03 09:21:00', 'pending', 'ONLINE-000003');

CREATE TABLE reviews (
    review_id SERIAL PRIMARY KEY,
    trip_id INT NOT NULL UNIQUE,
    rating INT NOT NULL
        CHECK (rating BETWEEN 1 AND 5),
    comment TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (trip_id)
        REFERENCES trips(trip_id)
);

INSERT INTO reviews
(trip_id, rating, comment, created_at)
VALUES
(1, 5, 'Excellent driver and comfortable trip.', '2026-09-02 12:30:00'),
(2, 4, 'Good service, arrived on time.', '2026-09-02 14:05:00'),
(3, 5, 'Very comfortable car and polite driver.', '2026-09-03 09:25:00');

COMMIT;

SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM public.customers
UNION ALL
SELECT 'drivers', COUNT(*) FROM public.drivers
UNION ALL
SELECT 'vehicle_types', COUNT(*) FROM public.vehicle_types
UNION ALL
SELECT 'vehicles', COUNT(*) FROM public.vehicles
UNION ALL
SELECT 'driver_vehicle', COUNT(*) FROM public.driver_vehicle
UNION ALL
SELECT 'addresses', COUNT(*) FROM public.addresses
UNION ALL
SELECT 'order_statuses', COUNT(*) FROM public.order_statuses
UNION ALL
SELECT 'tariffs', COUNT(*) FROM public.tariffs
UNION ALL
SELECT 'promocodes', COUNT(*) FROM public.promocodes
UNION ALL
SELECT 'orders', COUNT(*) FROM public.orders
UNION ALL
SELECT 'trips', COUNT(*) FROM public.trips
UNION ALL
SELECT 'payment_methods', COUNT(*) FROM public.payment_methods
UNION ALL
SELECT 'payments', COUNT(*) FROM public.payments
UNION ALL
SELECT 'reviews', COUNT(*) FROM public.reviews;
