-- =============================================
-- Customer-Based Monitoring Tables
-- SQL Server Monitoring Database Extension
-- =============================================

USE SQLServerMonitoring;
GO

-- =============================================
-- Table: Customers
-- Stores customer information
-- =============================================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Customers')
BEGIN
    CREATE TABLE Customers (
        CustomerID INT PRIMARY KEY IDENTITY(1,1),
        CustomerName NVARCHAR(200) NOT NULL,
        Priority NVARCHAR(20) NOT NULL CHECK (Priority IN ('Critical', 'High', 'Medium', 'Low')),
        ContactEmail NVARCHAR(200),
        ContactPhone NVARCHAR(50),
        IsActive BIT DEFAULT 1,
        CreatedDate DATETIME DEFAULT GETDATE(),
        ModifiedDate DATETIME DEFAULT GETDATE(),
        CONSTRAINT UQ_CustomerName UNIQUE (CustomerName)
    );
    
    PRINT 'Table Customers created successfully';
END
ELSE
BEGIN
    PRINT 'Table Customers already exists';
END
GO

-- =============================================
-- Table: CustomerServers
-- Maps customers to their SQL Server instances
-- =============================================
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'CustomerServers')
BEGIN
    CREATE TABLE CustomerServers (
        CustomerServerID INT PRIMARY KEY IDENTITY(1,1),
        CustomerID INT NOT NULL,
        ServerName NVARCHAR(200) NOT NULL,
        ServerInstance NVARCHAR(200) NOT NULL,
        Description NVARCHAR(500),
        IsActive BIT DEFAULT 1,
        CreatedDate DATETIME DEFAULT GETDATE(),
        ModifiedDate DATETIME DEFAULT GETDATE(),
        CONSTRAINT FK_CustomerServers_Customers FOREIGN KEY (CustomerID) 
            REFERENCES Customers(CustomerID) ON DELETE CASCADE,
        CONSTRAINT UQ_CustomerServer UNIQUE (CustomerID, ServerInstance)
    );
    
    PRINT 'Table CustomerServers created successfully';
END
ELSE
BEGIN
    PRINT 'Table CustomerServers already exists';
END
GO

-- =============================================
-- Insert Sample Customer Data (Top 10 Customers)
-- =============================================
IF NOT EXISTS (SELECT * FROM Customers)
BEGIN
    SET IDENTITY_INSERT Customers ON;
    
    INSERT INTO Customers (CustomerID, CustomerName, Priority, ContactEmail, ContactPhone, IsActive)
    VALUES 
        (1, 'Acme Corporation', 'High', 'dba@acmecorp.com', '+1-555-0101', 1),
        (2, 'TechVision Inc', 'High', 'support@techvision.com', '+1-555-0102', 1),
        (3, 'Global Finance Ltd', 'Critical', 'it@globalfinance.com', '+1-555-0103', 1),
        (4, 'HealthCare Systems', 'Critical', 'admin@healthcaresys.com', '+1-555-0104', 1),
        (5, 'RetailMax Group', 'High', 'tech@retailmax.com', '+1-555-0105', 1),
        (6, 'Manufacturing Pro', 'Medium', 'it@mfgpro.com', '+1-555-0106', 1),
        (7, 'Education Portal', 'Medium', 'support@eduportal.com', '+1-555-0107', 1),
        (8, 'Logistics Express', 'High', 'ops@logisticsexpress.com', '+1-555-0108', 1),
        (9, 'Media Solutions', 'Medium', 'tech@mediasolutions.com', '+1-555-0109', 1),
        (10, 'Insurance Partners', 'Critical', 'dba@insurancepartners.com', '+1-555-0110', 1);
    
    SET IDENTITY_INSERT Customers OFF;
    
    PRINT 'Sample customer data inserted successfully';
END
ELSE
BEGIN
    PRINT 'Customer data already exists';
END
GO

-- =============================================
-- Insert Sample Customer Server Mappings
-- =============================================
IF NOT EXISTS (SELECT * FROM CustomerServers)
BEGIN
    INSERT INTO CustomerServers (CustomerID, ServerName, ServerInstance, Description)
    VALUES 
        -- Acme Corporation
        (1, 'ACME-SQL-PROD-01', 'ACME-SQL-PROD-01\PRODUCTION', 'Primary Production Server'),
        (1, 'ACME-SQL-DR-01', 'ACME-SQL-DR-01\PRODUCTION', 'Disaster Recovery Server'),
        
        -- TechVision Inc
        (2, 'TECHV-SQL-01', 'TECHV-SQL-01\INSTANCE1', 'Main Database Server'),
        
        -- Global Finance Ltd
        (3, 'GFIN-SQL-PROD', 'GFIN-SQL-PROD', 'Financial Data Server'),
        (3, 'GFIN-SQL-REPORT', 'GFIN-SQL-REPORT', 'Reporting Server'),
        
        -- HealthCare Systems
        (4, 'HCS-SQL-MAIN', 'HCS-SQL-MAIN\SQLEXPRESS', 'Patient Management System'),
        
        -- RetailMax Group
        (5, 'RETAIL-SQL-01', 'RETAIL-SQL-01', 'E-commerce Database'),
        (5, 'RETAIL-SQL-02', 'RETAIL-SQL-02', 'Inventory Management'),
        
        -- Manufacturing Pro
        (6, 'MFG-SQL-PROD', 'MFG-SQL-PROD\PRODUCTION', 'Production Planning Server'),
        
        -- Education Portal
        (7, 'EDU-SQL-01', 'EDU-SQL-01', 'Student Information System'),
        
        -- Logistics Express
        (8, 'LOG-SQL-MAIN', 'LOG-SQL-MAIN\INSTANCE1', 'Tracking & Shipping Database'),
        (8, 'LOG-SQL-BACKUP', 'LOG-SQL-BACKUP\INSTANCE1', 'Backup Server'),
        
        -- Media Solutions
        (9, 'MEDIA-SQL-01', 'MEDIA-SQL-01', 'Content Management Server'),
        
        -- Insurance Partners
        (10, 'INS-SQL-PROD', 'INS-SQL-PROD\SQLSERVER', 'Policy Management System'),
        (10, 'INS-SQL-CLAIMS', 'INS-SQL-CLAIMS\SQLSERVER', 'Claims Processing Server');
    
    PRINT 'Sample customer server mappings inserted successfully';
END
ELSE
BEGIN
    PRINT 'Customer server mappings already exist';
END
GO

-- =============================================
-- View: vw_CustomerServerStatus
-- Current status of all customer servers
-- =============================================
IF EXISTS (SELECT * FROM sys.views WHERE name = 'vw_CustomerServerStatus')
    DROP VIEW vw_CustomerServerStatus;
GO

CREATE VIEW vw_CustomerServerStatus
AS
SELECT 
    c.CustomerID,
    c.CustomerName,
    c.Priority,
    c.ContactEmail,
    cs.ServerName,
    cs.ServerInstance,
    cs.Description,
    sa.IsAvailable,
    sa.ResponseTimeMs,
    sa.CheckTime,
    pm.CPUUsagePercent,
    pm.MemoryUsagePercent,
    pm.ActiveConnections,
    pm.BlockedSessions,
    (SELECT COUNT(*) FROM DatabaseAvailability da 
     WHERE da.ServerName = cs.ServerInstance 
     AND da.State = 'ONLINE'
     AND da.CheckTime = (SELECT MAX(CheckTime) FROM DatabaseAvailability WHERE ServerName = cs.ServerInstance)
    ) AS OnlineDatabaseCount,
    (SELECT COUNT(*) FROM DatabaseAvailability da 
     WHERE da.ServerName = cs.ServerInstance 
     AND da.State <> 'ONLINE'
     AND da.CheckTime = (SELECT MAX(CheckTime) FROM DatabaseAvailability WHERE ServerName = cs.ServerInstance)
    ) AS OfflineDatabaseCount
FROM Customers c
INNER JOIN CustomerServers cs ON c.CustomerID = cs.CustomerID
LEFT JOIN (
    SELECT ServerName, IsAvailable, ResponseTimeMs, CheckTime,
           ROW_NUMBER() OVER (PARTITION BY ServerName ORDER BY CheckTime DESC) AS rn
    FROM ServerAvailability
) sa ON cs.ServerInstance = sa.ServerName AND sa.rn = 1
LEFT JOIN (
    SELECT ServerName, CPUUsagePercent, MemoryUsagePercent, ActiveConnections, BlockedSessions,
           ROW_NUMBER() OVER (PARTITION BY ServerName ORDER BY CollectionTime DESC) AS rn
    FROM PerformanceMetrics
) pm ON cs.ServerInstance = pm.ServerName AND pm.rn = 1
WHERE c.IsActive = 1 AND cs.IsActive = 1;
GO

PRINT 'View vw_CustomerServerStatus created successfully';
GO

-- =============================================
-- Stored Procedure: sp_GetCustomerStatus
-- Get complete status for a specific customer
-- =============================================
IF EXISTS (SELECT * FROM sys.procedures WHERE name = 'sp_GetCustomerStatus')
    DROP PROCEDURE sp_GetCustomerStatus;
GO

CREATE PROCEDURE sp_GetCustomerStatus
    @CustomerID INT
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Customer Information
    SELECT 
        CustomerID,
        CustomerName,
        Priority,
        ContactEmail,
        ContactPhone
    FROM Customers
    WHERE CustomerID = @CustomerID AND IsActive = 1;
    
    -- Server Status
    SELECT * FROM vw_CustomerServerStatus
    WHERE CustomerID = @CustomerID
    ORDER BY ServerName;
    
    -- Database Status
    SELECT 
        cs.ServerInstance,
        da.DatabaseName,
        da.State,
        da.RecoveryModel,
        da.SizeMB,
        da.CompatibilityLevel,
        da.CheckTime
    FROM CustomerServers cs
    INNER JOIN DatabaseAvailability da ON cs.ServerInstance = da.ServerName
    WHERE cs.CustomerID = @CustomerID
    AND da.CheckTime = (SELECT MAX(CheckTime) FROM DatabaseAvailability WHERE ServerName = cs.ServerInstance)
    ORDER BY cs.ServerInstance, da.DatabaseName;
    
    -- Summary Statistics
    SELECT 
        COUNT(DISTINCT cs.ServerInstance) AS TotalServers,
        SUM(CASE WHEN sa.IsAvailable = 1 THEN 1 ELSE 0 END) AS AvailableServers,
        SUM(CASE WHEN sa.IsAvailable = 0 OR sa.IsAvailable IS NULL THEN 1 ELSE 0 END) AS UnavailableServers,
        COUNT(DISTINCT da.DatabaseName) AS TotalDatabases,
        SUM(CASE WHEN da.State = 'ONLINE' THEN 1 ELSE 0 END) AS OnlineDatabases,
        SUM(CASE WHEN da.State <> 'ONLINE' THEN 1 ELSE 0 END) AS OfflineDatabases
    FROM CustomerServers cs
    LEFT JOIN (
        SELECT ServerName, IsAvailable,
               ROW_NUMBER() OVER (PARTITION BY ServerName ORDER BY CheckTime DESC) AS rn
        FROM ServerAvailability
    ) sa ON cs.ServerInstance = sa.ServerName AND sa.rn = 1
    LEFT JOIN (
        SELECT ServerName, DatabaseName, State,
               ROW_NUMBER() OVER (PARTITION BY ServerName, DatabaseName ORDER BY CheckTime DESC) AS rn
        FROM DatabaseAvailability
    ) da ON cs.ServerInstance = da.ServerName AND da.rn = 1
    WHERE cs.CustomerID = @CustomerID AND cs.IsActive = 1;
END
GO

PRINT 'Stored Procedure sp_GetCustomerStatus created successfully';
GO

-- =============================================
-- Stored Procedure: sp_GetAllCustomersSummary
-- Get summary for all customers
-- =============================================
IF EXISTS (SELECT * FROM sys.procedures WHERE name = 'sp_GetAllCustomersSummary')
    DROP PROCEDURE sp_GetAllCustomersSummary;
GO

CREATE PROCEDURE sp_GetAllCustomersSummary
AS
BEGIN
    SET NOCOUNT ON;
    
    SELECT 
        c.CustomerID,
        c.CustomerName,
        c.Priority,
        c.ContactEmail,
        COUNT(DISTINCT cs.ServerInstance) AS TotalServers,
        SUM(CASE WHEN sa.IsAvailable = 1 THEN 1 ELSE 0 END) AS AvailableServers,
        COUNT(DISTINCT da.DatabaseName) AS TotalDatabases,
        SUM(CASE WHEN da.State = 'ONLINE' THEN 1 ELSE 0 END) AS OnlineDatabases
    FROM Customers c
    INNER JOIN CustomerServers cs ON c.CustomerID = cs.CustomerID
    LEFT JOIN (
        SELECT ServerName, IsAvailable,
               ROW_NUMBER() OVER (PARTITION BY ServerName ORDER BY CheckTime DESC) AS rn
        FROM ServerAvailability
    ) sa ON cs.ServerInstance = sa.ServerName AND sa.rn = 1
    LEFT JOIN (
        SELECT ServerName, DatabaseName, State,
               ROW_NUMBER() OVER (PARTITION BY ServerName, DatabaseName ORDER BY CheckTime DESC) AS rn
        FROM DatabaseAvailability
    ) da ON cs.ServerInstance = da.ServerName AND da.rn = 1
    WHERE c.IsActive = 1 AND cs.IsActive = 1
    GROUP BY c.CustomerID, c.CustomerName, c.Priority, c.ContactEmail
    ORDER BY 
        CASE c.Priority 
            WHEN 'Critical' THEN 1 
            WHEN 'High' THEN 2 
            WHEN 'Medium' THEN 3 
            WHEN 'Low' THEN 4 
        END,
        c.CustomerName;
END
GO

PRINT 'Stored Procedure sp_GetAllCustomersSummary created successfully';
GO

-- =============================================
-- Test the setup
-- =============================================
PRINT '';
PRINT '==============================================';
PRINT 'Customer Monitoring Tables Setup Complete!';
PRINT '==============================================';
PRINT '';
PRINT 'Tables Created:';
PRINT '  - Customers';
PRINT '  - CustomerServers';
PRINT '';
PRINT 'Views Created:';
PRINT '  - vw_CustomerServerStatus';
PRINT '';
PRINT 'Stored Procedures Created:';
PRINT '  - sp_GetCustomerStatus';
PRINT '  - sp_GetAllCustomersSummary';
PRINT '';
PRINT 'Sample Data:';
SELECT COUNT(*) AS TotalCustomers FROM Customers;
SELECT COUNT(*) AS TotalCustomerServers FROM CustomerServers;
PRINT '';
PRINT 'Test Query - Top 10 Customers:';
SELECT CustomerID, CustomerName, Priority, ContactEmail 
FROM Customers 
ORDER BY CustomerID;
GO

-- Made with Bob
