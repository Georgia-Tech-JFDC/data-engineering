TRUNCATE sga_doc_staging;

-- 6. Insert with a date_approved earlier than date_created (invalid timestamp logic)
INSERT INTO sga_doc_staging VALUES
(6, 1000, '2024-10-28 10:00:00', '2024-10-27 10:00:00', 600, 600, 'A');

-- 7. Insert with negative total_amount_requested
INSERT INTO sga_doc_staging VALUES
(7, 1000, '2024-10-27 10:00:00', '2024-10-28 10:00:00', -50, 600, 'A');

-- 8. Insert with reviewer_adjusted_total > total_amount_requested
INSERT INTO sga_doc_staging VALUES
(8, 1000, '2024-10-27 10:00:00', '2024-10-28 10:00:00', 500, 600, 'A');

-- 9. Insert with NULL reviewer_adjusted_total
INSERT INTO sga_doc_staging VALUES
(9, 1000, '2024-10-27 10:00:00', '2024-10-28 10:00:00', 500, NULL, 'A');

-- 10. Insert with a non-'A' document_type (unexpected enum)
INSERT INTO sga_doc_staging VALUES
(10, 1000, '2024-10-27 10:00:00', '2024-10-28 10:00:00', 700, 700, 'X');

-- 11. Insert with same billing_number but different org_id (test duplicate billing logic across orgs)
INSERT INTO sga_doc_staging VALUES
(5, 2000, '2024-10-29 10:00:00', '2024-10-30 10:00:00', 800, 800, 'A');

-- 12. Insert with NULL document_type
INSERT INTO sga_doc_staging VALUES
(12, 1000, '2024-10-27 10:00:00', '2024-10-28 10:00:00', 900, 900, NULL);

-- 13. Insert with date_created = date_approved
INSERT INTO sga_doc_staging VALUES
(13, 1000, '2024-10-27 10:00:00', '2024-10-27 10:00:00', 1000, 1000, 'A');

SELECT * from sga_doc_staging;

SELECT insert_and_validate_sga_docs();

SELECT * FROM sga_document;



