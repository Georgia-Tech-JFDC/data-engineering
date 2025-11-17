-- Reset
DROP TABLE IF EXISTS transactions;
DROP TABLE IF EXISTS sofo_purchase_request;
DROP TABLE IF EXISTS sga_document;
DROP TABLE IF EXISTS organization;

-- Creating types
DROP TYPE IF EXISTS doc_type CASCADE;
CREATE TYPE doc_type AS ENUM('A', 'B');



-- Staging tables
DROP TABLE IF EXISTS org_staging;
DROP TABLE IF EXISTS purchase_req_staging;
DROP TABLE IF EXISTS sga_doc_staging;
DROP TABLE IF EXISTS transaction_staging;

CREATE TABLE org_staging (
	org_id INT,
	org_name VARCHAR(512),
	org_description VARCHAR(512),
	active BOOLEAN
);

CREATE TABLE sga_doc_staging ( -- Represents SGA Funding Request
	billing_number INT,
	org_id INT,
	date_created TIMESTAMP,
	date_approved TIMESTAMP,
	total_amount_requested DECIMAL,
	reviewer_adjusted_total DECIMAL,
	document_type CHAR(1)
);

CREATE TABLE purchase_req_staging (
	pr_id NUMERIC,
	external_account_id CHAR(9),
	org_id INT,
	submitted_total DECIMAL,
	approved_total DECIMAL,
	submitted_date TIMESTAMP,
	approved_date TIMESTAMP
);

CREATE TABLE transaction_staging (
	billing_number INT,
	transaction_id CHAR(10),
	org_id INT,
	purchase_request_id NUMERIC,

	-- Simple Attributes
	section_letter CHAR(1),
	line_item_number INT,
	item_description VARCHAR,
	amount_requested DECIMAL,
	requestee VARCHAR
);


-- Organization table
CREATE TABLE organization (
    org_id INT NOT NULL,
    org_name VARCHAR(512) NOT NULL,
	org_description VARCHAR(512) DEFAULT NULL,
    active BOOLEAN DEFAULT TRUE,

	PRIMARY KEY (org_id)
);



-- Create function that queries for section totals
CREATE OR REPLACE FUNCTION section_totals(i_billing_number INT)
RETURNS TABLE (
	section_name CHAR,
	total_amount DECIMAL
) AS $$
BEGIN
	IF i_billing_number IN (SELECT billing_number FROM sga_document) THEN
		RETURN QUERY
		SELECT section_letter,  SUM(amount_requested) FROM transactions WHERE billing_number = i_billing_number
		GROUP BY section_letter;

	ELSE
		RAISE EXCEPTION 'No bill with billing number % exists.', i_billing_number;
	END IF;
END;
$$ LANGUAGE plpgsql IMMUTABLE;



CREATE TABLE sga_document ( -- Represents SGA Funding Request
	billing_number INT NOT NULL UNIQUE,
	org_id INT NOT NULL,
	date_created TIMESTAMP NOT NULL,
	date_approved TIMESTAMP,
	total_amount_requested DECIMAL NOT NULL,
	reviewer_adjusted_total DECIMAL NOT NULL,
	document_type CHAR(1) NOT NULL,

	
	-- Primary Key
	PRIMARY KEY (billing_number, org_id),

	-- Foreign Keys
	FOREIGN KEY (org_id) REFERENCES organization(org_id) 
		ON DELETE RESTRICT
);


CREATE TABLE sofo_purchase_request (
	pr_id NUMERIC NOT NULL, -- primary key
	external_account_id CHAR(9) NOT NULL,
	org_id INT NOT NULL,
	submitted_total DECIMAL NOT NULL,
	approved_total DECIMAL,
	submitted_date TIMESTAMP NOT NULL,
	approved_date TIMESTAMP NOT NULL,

	
	FOREIGN KEY (org_id) REFERENCES organization(org_id)
		ON DELETE RESTRICT
		ON UPDATE CASCADE,

	PRIMARY KEY (pr_id)
);



CREATE TABLE transactions (
	billing_number INT NOT NULL,
	transaction_id CHAR(10) NOT NULL, -- The transaction id we talked about [billing_number][section][line item]
	org_id INT NOT NULL,
	purchase_request_id NUMERIC DEFAULT -1,

	-- Simple Attributes
	section_letter CHAR(1) NOT NULL,
	line_item_number INT NOT NULL,
	item_description VARCHAR DEFAULT NULL,
	amount_requested DECIMAL NOT NULL,
	requestee VARCHAR DEFAULT NULL,

	-- Foreign Keys
	FOREIGN KEY (billing_number, org_id) REFERENCES sga_document(billing_number, org_id),
	FOREIGN KEY (purchase_request_id) REFERENCES sofo_purchase_request(pr_id),

	-- Primary Key
	PRIMARY KEY (transaction_id)
);