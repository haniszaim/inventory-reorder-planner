-- SIMULATED DATA: these values are assumptions, not Walmart records
CREATE TABLE supplier_simulated (
    cat_id              text          PRIMARY KEY,
    supplier_name       text          NOT NULL,
    avg_lead_time_days  numeric(4,1)  NOT NULL,
    std_lead_time_days  numeric(4,1)  NOT NULL,
    max_lead_time_days  integer       NOT NULL,
    service_level       numeric(4,2)  NOT NULL,
    z_score             numeric(4,2)  NOT NULL
);

INSERT INTO supplier_simulated VALUES
    ('FOODS',     'Simulated Supplier A',  3, 0.5,  5, 0.98, 2.05),
    ('HOUSEHOLD', 'Simulated Supplier B',  7, 1.5, 10, 0.95, 1.65),
    ('HOBBIES',   'Simulated Supplier C', 10, 2.0, 15, 0.90, 1.28);

SELECT * FROM supplier_simulated;