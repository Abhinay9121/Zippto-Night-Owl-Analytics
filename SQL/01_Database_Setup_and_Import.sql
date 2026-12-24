SHOW GLOBAL VARIABLES LIKE 'local_infile';

SHOW VARIABLES LIKE 'secure_file_priv';

USE zippto_analytics;

CREATE TABLE cleaned_orders_stage LIKE cleaned_orders;