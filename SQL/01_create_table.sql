CREATE TABLE sales (
    item_id      text          NOT NULL,
    dept_id      text          NOT NULL,
    cat_id       text          NOT NULL,
    store_id     text          NOT NULL,
    d            text          NOT NULL,
    units_sold   integer       NOT NULL CHECK (units_sold >= 0),
    sale_date    date          NOT NULL,
    wm_yr_wk     integer       NOT NULL,
    weekday      text          NOT NULL,
    event_name_1 text,
    event_type_1 text,
    event_name_2 text,
    event_type_2 text,
    snap_ca      smallint      NOT NULL,
    sell_price   numeric(8,2)  NOT NULL,
    PRIMARY KEY (store_id, item_id, sale_date)
);