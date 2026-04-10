CREATE TABLE IF NOT EXISTS records (
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL,
    age INTEGER NOT NULL,
    score NUMERIC(10, 4) NOT NULL,
    active BOOLEAN NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_records_active ON records(active);
CREATE INDEX IF NOT EXISTS idx_records_created_at ON records(created_at);

DO $$
DECLARE
    row_count BIGINT;
BEGIN
    SELECT COUNT(*) INTO row_count FROM records;
    IF row_count >= 10000000 THEN
        RAISE NOTICE 'Table already populated with % rows. Skipping.', row_count;
    ELSE
        RAISE NOTICE 'Populating table with 10 million rows...';

        INSERT INTO records (name, email, age, score, active, created_at)
        SELECT
            'User_' || gs AS name,
            'user_' || gs || '@example.com' AS email,
            (18 + (gs % 62)) AS age,
            ROUND((random() * 1000)::NUMERIC, 4) AS score,
            (gs % 2 = 0) AS active,
            NOW() - (gs % 3650 || ' days')::INTERVAL AS created_at
        FROM generate_series(1, 10000000) AS gs;

        RAISE NOTICE 'Done. Inserted 10 million rows.';
    END IF;
END $$;
