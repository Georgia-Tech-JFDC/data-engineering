

/* Basic Data Workflow for insertion:

1. We get the API Data from two API's, using parameters such as date to get all the new entries past a certain date or all entries before a certain date
    - Engage API -> organization info
    - Engage API -> SGA Bills and budget requests
    - Workday API -> SOFO purchase requests


2. We extract the relevant information from these JSON objects and store it in a temporary csv table format (makes it easier for bulk loading in psql).
For this, we want match exactly how the tables are structured in our database.
    - Organziation table
        - Any new organizations that were registered and their info
    - SGA Document Table (Contains bills/budget requests)
        - any new bills that were submitted to sga
    - SOFO Purchase Request Table
        - any new purchase requests that were submitted and their status
    - Transaction Table (more like items conceptually)
        - From the sga documents and purchase requests, all the transactions/individual line items
        - Each transaction MUST reference an sga document and can reference a purchse request (in the schema)

    When we store these CSV's we don't do any validation we do that in SQL

3. After we have the CSV, we use airflow's PostgresHook to mass load the csv data into four staging table for each actual table. Again, these staging tables have
no constraints.

4. We then use the 4 functions below to transfer data from the staging functions into the actual tables. This is where the validation happens.
After we're done transferring data, the staging tables are cleared for saving memory and preparation for later use.

THIS ENTIRE WORKFLOW IS RUN ONCE EVERY WEEK (tentative)

** QUESTION: Currently, if the data in the staging table has some errors, we just ignore it, are there any scenarios where 
we could transform or 'fix' the data and still insert it? Something we'll have to think about
*/


CREATE OR REPLACE FUNCTION insert_and_validate_orgs()
RETURNS BOOLEAN AS $$
DECLARE
    successful BOOLEAN := TRUE;
BEGIN
    MERGE INTO organization o
    USING (
        SELECT * FROM org_staging
        WHERE org_id IS NOT NULL
    ) s
    ON o.org_id = s.org_id
    WHEN NOT MATCHED THEN
        INSERT (org_id, org_name, org_description)
        VALUES (s.org_id, s.org_name, s.org_description);

    TRUNCATE org_staging;

    RETURN successful;
END;
$$ LANGUAGE plpgsql VOLATILE;



CREATE OR REPLACE FUNCTION insert_and_validate_sga_docs()
RETURNS BOOLEAN AS $$
DECLARE
    successful BOOLEAN := TRUE;
BEGIN

    -- If the reviewer adjusted total is null, then we just assume its the same as total
    --! This is a temporary placeholder, TODO: Ask soham/harshin what we would want to do in this case
    UPDATE sga_doc_staging o
    SET reviewer_adjusted_total = total_amount_requested
    WHERE reviewer_adjusted_total IS NULL; 

    MERGE INTO sga_document o
    USING (
        SELECT * FROM sga_doc_staging
        WHERE 
            (billing_number IS NOT NULL) AND -- we have a billing number
            (org_id IN (SELECT org_id FROM organization) ) AND-- org exists
            (date_created IS NOT NULL) AND
            (date_approved IS NOT NULL) AND
            (date_approved > date_created) AND
            document_type IN ('A', 'B') AND
            total_amount_requested > 0
    ) s
    ON o.billing_number = s.billing_number AND o.org_id = s.org_id
    WHEN NOT MATCHED THEN
        INSERT (
            billing_number, 
            org_id,
            date_created, 
            date_approved, 
            total_amount_requested, 
            reviewer_adjusted_total, 
            document_type)
        VALUES (
            s.billing_number, 
            s.org_id,
            s.date_created, 
            s.date_approved, 
            s.total_amount_requested, 
            s.reviewer_adjusted_total, 
            s.document_type
        );

    TRUNCATE sga_doc_staging;

    RETURN successful;
END;
$$ LANGUAGE plpgsql VOLATILE;


-- TODO: @Rohan, this is very similar to the insert_and_validate_sga_docs() function
-- This function will look at the staging table for purchase requests and add the rows that are 'new'
-- By new, we want different pr_id's and if not we just ignore it since its not new data
-- We also want to make sure that the constraints in the actual pr schema are met
-- This will be almost identical to the insert_and_validate_sga_docs function in terms
-- stucture so you can use that as a guide.
-- Also, account for as many 'cases' as you can. Some basic ones are (but im sure theres more that i havent thought of yet)
--  - 1. New pr_id and the org requesting it exists -> perfect scenario, we just add this to the db
--  - 2. Existing pr_id -> Do nothing, its not new data

CREATE OR REPLACE FUNCTION insert_and_validate_pr()
RETURNS BOOLEAN AS $$
DECLARE
    successful BOOLEAN := TRUE;
    rows_ready_for_insert INT;
BEGIN
    UPDATE purchase_req_staging
    SET approved_total = submitted_total
    WHERE approved_total IS NULL;

    SELECT COUNT(*) INTO rows_ready_for_insert
    FROM purchase_req_staging
    WHERE
        pr_id IS NOT NULL AND
        org_id IN (SELECT org_id FROM organization) AND
        submitted_date IS NOT NULL AND
        approved_date IS NOT NULL AND
        submitted_total IS NOT NULL;

    RAISE NOTICE 'Rows eligible for insert: %', rows_ready_for_insert;

    IF rows_ready_for_insert = 0 THEN
        RAISE NOTICE 'No valid rows to insert.';
        RETURN FALSE;
    END IF;

    BEGIN
        MERGE INTO sofo_purchase_request o
        USING (
            SELECT * FROM purchase_req_staging
            WHERE
                pr_id IS NOT NULL AND
                org_id IN (SELECT org_id FROM organization) AND
                submitted_date IS NOT NULL AND
                approved_date IS NOT NULL AND
                submitted_total IS NOT NULL AND
                approved_total <= submitted_total
        ) s
        ON o.pr_id = s.pr_id
        WHEN NOT MATCHED THEN
            INSERT (
                pr_id, 
                external_account_id, 
                submitted_total, 
                approved_total, 
                org_id, 
                submitted_date, 
                approved_date)
            VALUES (
                s.pr_id, 
                s.external_account_id, 
                s.submitted_total, 
                s.approved_total, 
                s.org_id, 
                s.submitted_date, 
                s.approved_date
            );
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'MERGE failed: %', SQLERRM;
        successful := FALSE;
    END;

    RETURN successful;
END;
$$ LANGUAGE plpgsql VOLATILE;



CREATE OR REPLACE FUNCTION insert_and_validate_transaction()
RETURNS BOOLEAN AS $$
DECLARE
    successful BOOLEAN := TRUE;
BEGIN

    MERGE INTO transactions o
    USING (
        SELECT * FROM transaction_staging 
        WHERE (
            transaction_id IS NOT NULL AND
            SUBSTRING(transaction_id, 1, 6) = billing_number AND
            (billing_number, org_id) IN (SELECT (billing_number, org_id) FROM sga_document) AND
            (purchase_request_id IN (SELECT pr_id FROM sofo_purchase_request) OR purchase_request_id = -1) AND
            org_id IN (SELECT org_id FROM organization) AND -- Might be redundant
            amount_requested IS NOT NULL AND amount_requested > 0
        )) s
        ON o.transaction_id = s.transaction_id
        WHEN NOT MATCHED THEN
            INSERT (
                billing_number,
                transaction_id,
                org_id,
                purchase_request_id,
                section_letter,
                line_item_number,
                item_description,
                amount_requested,
                requestee
            ) VALUES (
                s.billing_number,
                s.transaction_id,
                s.org_id,
                s.purchase_request_id,
                s.section_letter,
                s.line_item_number,
                s.item_description,
                s.amount_requested,
                s.requestee
            );

        TRUNCATE transaction_staging;
END;
$$ LANGUAGE plpgsql VOLATILE;

