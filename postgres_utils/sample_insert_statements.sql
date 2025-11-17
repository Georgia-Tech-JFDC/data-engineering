DELETE FROM transactions;
DELETE FROM sofo_purchase_request;
DELETE FROM sga_document;
DELETE FROM organization;


-- Inserting SAMPLE VALUES

INSERT INTO organization (org_id, org_name, org_description, active) VALUES
	(1000, 'GT Rambling Wreck Club', 'The Rambling Reck Club', TRUE),
	(1001, 'GT Robotics Society', 'Promoting robotics and automation projects among students', TRUE),
	(1002, 'GT Art Collective', 'A community for artists to collaborate and showcase their work', TRUE),
	(1003, 'GT Hiking Club', 'Organizing hikes and outdoor adventures around Georgia', TRUE),
	(1004, 'GT Esports League', 'Competitive and casual gaming community at Georgia Tech', TRUE),
	(1005, 'GT Women in STEM', 'Support and empowerment for women pursuing STEM fields', TRUE),
	(1006, 'GT Chess Club', 'Casual and competitive chess playing and tournaments', TRUE),
	(1007, 'GT Volunteer Corps', 'Community service and volunteering opportunities', TRUE),
	(1008, 'GT Debate Union', 'Fostering public speaking and debate skills', TRUE),
	(1009, 'GT Astronomy Society', 'Exploring the universe through stargazing and lectures', TRUE);


INSERT INTO sga_document (
  billing_number, org_id, date_created, date_approved, 
  total_amount_requested, reviewer_adjusted_total, document_type
) VALUES
(2001, 1000, '2025-03-01 10:00:00', '2025-03-03 15:30:00', 500.00, 450.00, 'A'),
(2002, 1001, '2025-03-05 14:00:00', '2025-03-07 10:00:00', 750.00, 700.00, 'B'),
(2003, 1002, '2025-03-10 09:30:00', '2025-03-12 12:45:00', 320.00, 320.00, 'A'),
(2004, 1003, '2025-03-15 11:15:00', '2025-03-17 16:00:00', 1000.00, 950.00, 'B'),
(2005, 1004, '2025-03-20 08:45:00', '2025-03-21 14:20:00', 150.00, 150.00, 'A'),
(2006, 1005, '2025-03-22 13:50:00', '2025-03-24 17:30:00', 420.00, 400.00, 'A'),
(2007, 1006, '2025-03-25 09:00:00', '2025-03-27 11:15:00', 610.00, 580.00, 'B'),
(2008, 1007, '2025-03-28 15:10:00', '2025-03-30 13:00:00', 250.00, 250.00, 'A'),
(2009, 1008, '2025-04-01 10:40:00', '2025-04-03 09:00:00', 890.00, 870.00, 'B'),
(2010, 1009, '2025-04-05 14:25:00', '2025-04-07 12:45:00', 300.00, 280.00, 'A');


INSERT INTO sofo_purchase_request (
	pr_id, external_account_id, submitted_total, approved_total,
	org_id, submitted_date, approved_date
) VALUES
(300001, 'ACC123456', 500.00, 480.00, 1000, '2025-04-01 10:00:00', '2025-04-03 14:00:00'),
(300002, 'ACC234567', 750.00, 700.00, 1001, '2025-04-02 11:30:00', '2025-04-04 09:00:00'),
(300003, 'ACC345678', 200.00, 200.00, 1002, '2025-04-03 12:15:00', '2025-04-05 15:30:00'),
(300004, 'ACC456789', 650.00, 630.00, 1003, '2025-04-04 14:45:00', '2025-04-06 13:20:00'),
(300005, 'ACC567890', 1000.00, 950.00, 1004, '2025-04-05 09:00:00', '2025-04-07 11:00:00'),
(300006, 'ACC678901', 375.00, 360.00, 1005, '2025-04-06 16:10:00', '2025-04-08 10:45:00'),
(300007, 'ACC789012', 420.00, 400.00, 1006, '2025-04-07 13:30:00', '2025-04-09 12:00:00'),
(300008, 'ACC890123', 275.00, 275.00, 1007, '2025-04-08 15:00:00', '2025-04-10 14:30:00'),
(300009, 'ACC901234', 600.00, 580.00, 1008, '2025-04-09 10:30:00', '2025-04-11 09:45:00'),
(300010, 'ACC012345', 800.00, 750.00, 1009, '2025-04-10 11:50:00', '2025-04-12 16:20:00');

INSERT INTO transactions (
  billing_number, transaction_id, org_id, purchase_request_id,
  section_letter, line_item_number, item_description,
  amount_requested, requestee
) VALUES
(2001, '123456aA01', 1000, 300001, 'A', 1, 'Poster printing', 100.00, 'Alice Kim'),
(2001, '123456aA02', 1000, 300001, 'A', 2, 'Snacks for meeting', 80.00, 'Alice Kim'),
(2002, '123457bB01', 1001, 300002, 'B', 1, 'Robot parts', 300.00, 'Brian Lee'),
(2002, '123457bB02', 1001, 300002, 'B', 2, 'Batteries', 50.00, 'Brian Lee'),
(2003, '123458aC01', 1002, 300003, 'C', 1, 'Paint supplies', 120.00, 'Claire Zhang'),
(2003, '123458aC02', 1002, 300003, 'C', 2, 'Canvas', 80.00, 'Claire Zhang'),
(2004, '123459bD01', 1003, 300004, 'D', 1, 'Bus rental for hike', 400.00, 'David Park'),
(2004, '123459bD02', 1003, 300004, 'D', 2, 'First aid kits', 80.00, 'David Park'),
(2005, '123460aE01', 1004, 300005, 'E', 1, 'Tournament fees', 200.00, 'Emily Nguyen'),
(2005, '123460aE02', 1004, 300005, 'E', 2, 'T-Shirts', 150.00, 'Emily Nguyen'),
(2006, '123461aF01', 1005, 300006, 'F', 1, 'STEM panel supplies', 250.00, 'Fatima Patel'),
(2006, '123461aF02', 1005, 300006, 'F', 2, 'Flyers', 50.00, 'Fatima Patel'),
(2007, '123462bG01', 1006, 300007, 'G', 1, 'Chess boards', 180.00, 'George Lin'),
(2007, '123462bG02', 1006, 300007, 'G', 2, 'Medals', 100.00, 'George Lin'),
(2008, '123463aH01', 1007, 300008, 'H', 1, 'Volunteer shirts', 120.00, 'Hannah Wright'),
(2008, '123463aH02', 1007, 300008, 'H', 2, 'Water bottles', 80.00, 'Hannah Wright'),
(2009, '123464bI01', 1008, 300009, 'I', 1, 'Debate trophies', 200.00, 'Ian Murphy'),
(2009, '123464bI02', 1008, 300009, 'I', 2, 'Mics rental', 160.00, 'Ian Murphy'),
(2010, '123465aJ01', 1009, 300010, 'J', 1, 'Telescope repair', 350.00, 'Jasmine Rivera'),
(2010, '123465aJ02', 1009, 300010, 'J', 2, 'Refreshments', 150.00, 'Jasmine Rivera'),
(2001, '123456aA03', 1000, 300001, 'A', 3, 'Stickers', 50.00, 'Alice Kim'),
(2002, '123457bB03', 1001, 300002, 'B', 3, '3D printer filament', 100.00, 'Brian Lee'),
(2004, '123459bD03', 1003, 300004, 'D', 3, 'Maps and signage', 70.00, 'David Park'),
(2005, '123460aE03', 1004, 300005, 'E', 3, 'Snacks for LAN party', 80.00, 'Emily Nguyen'),
(2007, '123462bG03', 1006, 300007, 'G', 3, 'Chess clocks', 100.00, 'George Lin');








