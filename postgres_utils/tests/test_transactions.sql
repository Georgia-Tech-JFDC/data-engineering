TRUNCATE transaction_staging;

-- Valid rows with matching billing_number, org_id, and purchase_request_id
INSERT INTO transaction_staging VALUES
    (2001, 'TXN1001', 1000, 1, 'A', 1, 'Office Supplies', 100.00, 'John Doe'),
    (2002, 'TXN1002', 1001, 2, 'B', 2, 'Event Supplies', 200.00, 'Jane Smith'), 

-- Invalid rows

    --Null transaction_id
    (NULL, 'TXN1003', 1000, 1, 'C', 3, 'Null Transaction ID', 300.00, 'Alice Johnson'),
    
    -- Duplicate transaction_id
    (2003, 'TXN1001', 1000, 1, 'C', 3, 'Duplicate Transaction', 300.00, 'Alice Johnson'),

    -- Missing billing_number
    (NULL, 'TXN1003', 1000, 1, 'D', 4, 'Missing Billing Number', 400.00, 'Bob Brown'),

    -- Negative amount_requested
    (2004, 'TXN1004', 1000, 1, 'E', 5, 'Negative Amount', -50.00, 'Charlie White'),

    -- NULL amount_requested
    (2005, 'TXN1005', 1000, 1, 'F', 6, 'Null Amount', NULL, 'David Green'),

    -- Non-existent org_id
    (2006, 'TXN1006', 9999, 1, 'G', 7, 'Invalid Org ID', 150.00, 'Eve Black'),

    -- Non-existent purchase_request_id
    (2007, 'TXN1007', 1000, 9999, 'H', 8, 'Invalid Purchase Request ID', 250.00, 'Frank Blue'),

    -- Insufficient balance (amount_requested > reviewer_adjusted_total in sga_document)
    (2008, 'TXN1008', 1000, 1, 'I', 9, 'Insufficient Balance', 1000.00, 'Grace Yellow'),

    -- Valid row with NULL purchase_request_id (allowed if -1 is valid in the schema)
    (2009, 'TXN1009', 1000, -1, 'J', 10, 'No Purchase Request', 500.00, 'Hank Orange');

-- Additional edge cases
    -- Valid row with matching org_id but mismatched billing_number
    (2010, 'TXN1010', 1000, 1, 'K', 11, 'Mismatched Billing Number', 600.00, 'Ivy Purple'),

    -- Valid row with matching billing_number but mismatched org_id
    (2001, 'TXN1011', 1002, 1, 'L', 12, 'Mismatched Org ID', 700.00, 'Jack Red');

SELECT * FROM transaction_staging;

SELECT insert_and_validate_transaction();

SELECT * FROM transactions;