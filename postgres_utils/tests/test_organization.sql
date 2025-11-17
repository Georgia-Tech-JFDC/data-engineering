-- First truncate the staging table
TRUNCATE org_staging;


-- Add our thigns into org_staging

INSERT INTO org_staging VALUES -- duplicate, should not insert
(1000, 'GT Rambling Wreck Club', 'The Rambling Reck Club', true);

INSERT INTO org_staging VALUES -- completely new, should insert
(1010, 'GT Sports Parachute', 'Skydive go brrr', true);

INSERT INTO org_staging VALUES --TODO: This breaks, so add a check in the function for that
(NULL, 'GT Rocketry Club', 'Rocketry projects and launches', true);

INSERT INTO org_staging VALUES 
(1001, 'GT Robhajhfajksf', 'Robotics and automation projects for students', true);


SELECT * from org_staging;

SELECT insert_and_validate_orgs();

SELECT * from organization;