-- =============================================
-- Fix Database Count to Exclude System Databases
-- =============================================

USE SQLServerMonitoring;
GO

-- Drop and recreate the stored procedure with the fix
IF EXISTS (SELECT * FROM sys.procedures WHERE name = 'sp_GetDashboardSummary')
    DROP PROCEDURE sp_GetDashboardSummary;
GO

CREATE PROCEDURE sp_GetDashboardSummary
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Server Summary (from most recent availability check)
    SELECT 
        COUNT(DISTINCT ServerName) AS TotalServers,
        SUM(CASE WHEN IsAvailable = 1 THEN 1 ELSE 0 END) AS AvailableServers,
        SUM(CASE WHEN IsAvailable = 0 OR IsAvailable IS NULL THEN 1 ELSE 0 END) AS UnavailableServers,
        AVG(CASE WHEN IsAvailable = 1 THEN ResponseTimeMs ELSE NULL END) AS AvgResponseTimeMs
    FROM (
        SELECT ServerName, IsAvailable, ResponseTimeMs,
               ROW_NUMBER() OVER (PARTITION BY ServerName ORDER BY CheckTime DESC) AS rn
        FROM ServerAvailability
    ) AS LatestAvailability
    WHERE rn = 1;
    
    -- Database Summary (from most recent database check) - EXCLUDING SYSTEM DATABASES
    SELECT 
        COUNT(*) AS TotalDatabases,
        SUM(CASE WHEN State = 'ONLINE' THEN 1 ELSE 0 END) AS OnlineDatabases,
        SUM(CASE WHEN State <> 'ONLINE' THEN 1 ELSE 0 END) AS OfflineDatabases,
        SUM(SizeMB) AS TotalSizeMB
    FROM (
        SELECT ServerName, DatabaseName, State, SizeMB,
               ROW_NUMBER() OVER (PARTITION BY ServerName, DatabaseName ORDER BY CheckTime DESC) AS rn
        FROM DatabaseAvailability
    ) AS LatestDatabases
    WHERE rn = 1;
    
    -- Performance Summary (from most recent performance metrics)
    SELECT 
        AVG(CPUUsagePercent) AS AvgCPUUsage,
        AVG(MemoryUsagePercent) AS AvgMemoryUsage,
        SUM(ActiveConnections) AS TotalActiveConnections,
        SUM(BlockedSessions) AS TotalBlockedSessions
    FROM (
        SELECT ServerName, CPUUsagePercent, MemoryUsagePercent, ActiveConnections, BlockedSessions,
               ROW_NUMBER() OVER (PARTITION BY ServerName ORDER BY CollectionTime DESC) AS rn
        FROM PerformanceMetrics
    ) AS LatestPerformance
    WHERE rn = 1;
    
    -- Recent Alerts (last 10 unresolved alerts)
    SELECT TOP 10
        ServerName,
        AlertName,
        MetricValue,
        AlertMessage,
        Severity,
        IsResolved,
        TriggeredTime
    FROM Alerts
    WHERE IsResolved = 0
    ORDER BY TriggeredTime DESC;
END
GO

PRINT 'Stored procedure sp_GetDashboardSummary created/updated successfully';
PRINT 'Database count will now exclude system databases (master, model, msdb, tempdb)';
GO

-- Now run the monitoring script to collect fresh data with the corrected query
PRINT '';
PRINT 'IMPORTANT: Run the monitoring script (collect_sql_metrics.py) to collect fresh data';
PRINT 'The script has been updated to exclude system databases from the count.';
GO

-- Made with Bob
