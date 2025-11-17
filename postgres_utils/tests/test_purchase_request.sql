TRUNCATE purchase_req_staging;

-- Insert multiple staging rows
INSERT INTO purchase_req_staging VALUES
    -- VALID rows
    (500001, 'ACC100001', 1000, 600.00, NULL, '2025-06-10 09:00:00', '2025-06-12 10:00:00'),
    (500002, 'ACC100002', 1001, 800.00, 780.00, '2025-06-11 10:00:00', '2025-06-13 11:00:00'),
    (NULL, 'ACC100003', 1002, 500.00, NULL, '2025-06-10 09:30:00', '2025-06-12 10:30:00'),  -- pr_id NULL
    (500004, 'ACC100004', 9999, 700.00, NULL, '2025-06-10 10:00:00', '2025-06-12 11:00:00'),  -- org_id not in org table
    (500005, 'ACC100005', 1003, NULL, NULL, '2025-06-10 10:30:00', '2025-06-12 11:30:00'),   -- submitted_total NULL
    (500006, 'ACC100006', 1004, 900.00, NULL, NULL, '2025-06-12 12:00:00'),                   -- submitted_date NULL
    (500007, 'ACC100007', 1005, 1000.00, NULL, '2025-06-10 11:00:00', NULL);                  -- approved_date NULL


SELECT * from purchase_req_staging;
-- Execute the function
SELECT insert_and_validate_pr();

SELECT * from sofo_purchase_request
