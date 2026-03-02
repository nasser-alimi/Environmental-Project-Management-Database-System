DROP DATABASE IF EXISTS TermProject;
CREATE DATABASE TermProject;
USE TermProject;
-- LOCATION TABLE
CREATE TABLE Location (
    LocationID INT PRIMARY KEY,
    Region VARCHAR(100),
    EcosystemType VARCHAR(100)
);

-- PROJECT TABLE
CREATE TABLE Project (
    ProjectID INT PRIMARY KEY,
    Name VARCHAR(150),
    Type VARCHAR(100),
    StartDate DATE,
    EndDate DATE,
    Status VARCHAR(50),
    LocationID INT,
    FOREIGN KEY (LocationID) REFERENCES Location(LocationID)
);

-- STAFF TABLE
CREATE TABLE Staff (
    StaffID INT PRIMARY KEY,
    FirstName VARCHAR(100),
    LastName VARCHAR(100),
    Role VARCHAR(100),
    SalaryHourly DECIMAL(8,2),
    CHECK (SalaryHourly >= 0)
);

-- ASSIGNMENT (many-to-many)
CREATE TABLE Assignment (
    AssignmentID INT PRIMARY KEY,
    StaffID INT,
    ProjectID INT,
    HoursWorked DECIMAL(6,2),
    ProjectRole VARCHAR(100),
    FOREIGN KEY (StaffID) REFERENCES Staff(StaffID),
    FOREIGN KEY (ProjectID) REFERENCES Project(ProjectID)
);

-- OBSERVATION TABLE
CREATE TABLE Observation (
    ObservationID INT PRIMARY KEY,
    ProjectID INT,
    LocationID INT,
    MetricType VARCHAR(100),
    MetricValue DECIMAL(10,2),
    Timestamp DATETIME,
    FOREIGN KEY (ProjectID) REFERENCES Project(ProjectID),
    FOREIGN KEY (LocationID) REFERENCES Location(LocationID)
);

-- INDEX (required)
CREATE INDEX idx_project_location ON Project(LocationID);

-- Prevent ending a project before it starts
DELIMITER //

CREATE TRIGGER check_dates
BEFORE INSERT ON Project
FOR EACH ROW
BEGIN
    IF NEW.EndDate < NEW.StartDate THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'End date cannot be before start date';
    END IF;
END //

DELIMITER ;


INSERT INTO Location VALUES
(1, 'Central Texas', 'Grassland'),
(2, 'Southwest Desert', 'Desert');

INSERT INTO Project VALUES
(101, 'Prairie Restoration', 'Restoration', '2025-01-01', '2025-09-30', 'Active', 1),
(102, 'Wildlife Monitoring', 'Monitoring', '2025-03-01', '2025-12-01', 'Active', 2);

INSERT INTO Staff VALUES
(1, 'John', 'Westby', 'Data Analyst', 25.50),
(2, 'Emma', 'Lopez', 'Biologist', 32.00);

INSERT INTO Assignment VALUES
(1, 1, 101, 120.5, 'Data Modeling'),
(2, 2, 101, 88.0, 'Field Lead'),
(3, 2, 102, 42.0, 'Wildlife Specialist');

INSERT INTO Observation VALUES
(500, 101, 1, 'SpeciesCount', 240, '2025-03-10 10:00:00'),
(501, 101, 1, 'SpeciesCount', 260, '2025-05-10 10:00:00'),
(502, 102, 2, 'WaterQuality', 7.4, '2025-04-01 09:00:00');


-- List staff with the projects they worked on
SELECT s.FirstName, s.LastName, p.Name as Project, a.HoursWorked
FROM Staff s
JOIN Assignment a ON s.StaffID = a.StaffID
JOIN Project p ON p.ProjectID = a.ProjectID;


-- Projects where total staff hours > overall average staff hours
SELECT ProjectID, SUM(HoursWorked) AS TotalHours
FROM Assignment
GROUP BY ProjectID
HAVING SUM(HoursWorked) >
       (SELECT AVG(TotalHours)
        FROM (
            SELECT SUM(HoursWorked) AS TotalHours
            FROM Assignment
            GROUP BY ProjectID
        ) t);


-- Running change in species count over time ordered by date
SELECT 
    ObservationID,
    MetricValue,
    Timestamp,
    MetricValue - LAG(MetricValue) OVER (ORDER BY Timestamp) AS ChangeFromLast
FROM Observation
WHERE MetricType = 'SpeciesCount';


START TRANSACTION;

-- Add a new observation:
INSERT INTO Observation 
VALUES (503, 101, 1, 'SpeciesCount', 275, NOW());

-- Update project status if species count exceeds threshold
UPDATE Project
SET Status = 'Improving'
WHERE ProjectID = 101
  AND 275 > 250;

COMMIT;


-- Remove staff who have zero total hours
DELETE FROM Staff 
WHERE
    StaffID NOT IN (SELECT DISTINCT
        StaffID
    FROM
        Assignment);



