-- Q1. Top 5 Customers by Total Order Amount

SELECT TOP 5 
    c.CustomerID, 
    c.Name AS CustomerName, 
    SUM(so.TotalAmount) AS TotalSpent
FROM dbo.Customer c
JOIN dbo.SalesOrder so ON c.CustomerID = so.CustomerID
GROUP BY c.CustomerID, c.Name
ORDER BY TotalSpent DESC;

-- Q2. Suppliers with More Than 10 Products
SELECT 
    s.SupplierID, 
    s.Name AS SupplierName, 
    COUNT(DISTINCT pod.ProductID) AS ProductCount
FROM dbo.Supplier s
JOIN dbo.PurchaseOrder po ON s.SupplierID = po.SupplierID
JOIN dbo.PurchaseOrderDetail pod ON po.OrderID = pod.OrderID
GROUP BY s.SupplierID, s.Name
HAVING COUNT(DISTINCT pod.ProductID) > 10;

-- Q3. Products Ordered But Never Returned

SELECT 
    p.ProductID, 
    p.Name AS ProductName, 
    SUM(sod.Quantity) AS TotalOrderQuantity
FROM dbo.Product p
JOIN dbo.SalesOrderDetail sod ON p.ProductID = sod.ProductID
LEFT JOIN dbo.ReturnDetail rd ON sod.ProductID = rd.ProductID
WHERE rd.ProductID IS NULL
GROUP BY p.ProductID, p.Name;

-- Q4. Most Expensive Product per Category

SELECT 
    c.CategoryID, 
    c.Name AS CategoryName, 
    p.Name AS ProductName, 
    p.Price
FROM dbo.Category c
JOIN dbo.Product p ON c.CategoryID = p.CategoryID
WHERE p.Price = (
    SELECT MAX(Price) 
    FROM dbo.Product p2 
    WHERE p2.CategoryID = c.CategoryID
);

-- Q5. List Sales Orders with Full Details
SELECT 
    so.OrderID, 
    c.Name AS CustomerName, 
    p.Name AS ProductName, 
    cat.Name AS CategoryName, 
    s.Name AS SupplierName, 
    sod.Quantity
FROM dbo.SalesOrder so
JOIN dbo.Customer c ON so.CustomerID = c.CustomerID
JOIN dbo.SalesOrderDetail sod ON so.OrderID = sod.OrderID
JOIN dbo.Product p ON sod.ProductID = p.ProductID
JOIN dbo.Category cat ON p.CategoryID = cat.CategoryID
-- Joining with Supplier via Purchase records
LEFT JOIN dbo.PurchaseOrderDetail pod ON p.ProductID = pod.ProductID
LEFT JOIN dbo.PurchaseOrder po ON pod.OrderID = po.OrderID
LEFT JOIN dbo.Supplier s ON po.SupplierID = s.SupplierID;

-- Q6. Shipment Details with Warehouse and Manager

SELECT 
    sh.ShipmentID, 
    w.WarehouseID, -- Note: Warehouse table uses WarehouseID; Location Name can be joined if needed
    e.Name AS ManagerName, 
    p.Name AS ProductName, 
    sd.Quantity AS QuantityShipped, 
    sh.TrackingNumber
FROM dbo.Shipment sh
JOIN dbo.Warehouse w ON sh.WarehouseID = w.WarehouseID
JOIN dbo.Employee e ON w.ManagerID = e.EmployeeID
JOIN dbo.ShipmentDetail sd ON sh.ShipmentID = sd.ShipmentID
JOIN dbo.Product p ON sd.ProductID = p.ProductID;

-- Q7. Top 3 Highest-Value Orders Per Customer

SELECT CustomerID, CustomerName, OrderID, TotalAmount
FROM (
    SELECT 
        c.CustomerID, 
        c.Name AS CustomerName, 
        so.OrderID, 
        so.TotalAmount,
        RANK() OVER (PARTITION BY c.CustomerID ORDER BY so.TotalAmount DESC) as SalesRank
    FROM dbo.Customer c
    JOIN dbo.SalesOrder so ON c.CustomerID = so.CustomerID
) AS RankedOrders
WHERE SalesRank <= 3;

-- Q8. Sales History with Lead and Lag

SELECT 
    p.ProductID, 
    p.Name AS ProductName, 
    so.OrderID, 
    so.OrderDate, 
    sod.Quantity,
    LAG(sod.Quantity) OVER (PARTITION BY p.ProductID ORDER BY so.OrderDate) AS PrevQuantity,
    LEAD(sod.Quantity) OVER (PARTITION BY p.ProductID ORDER BY so.OrderDate) AS NextQuantity
FROM dbo.Product p
JOIN dbo.SalesOrderDetail sod ON p.ProductID = sod.ProductID
JOIN dbo.SalesOrder so ON sod.OrderID = so.OrderID;

-- Q9. Create View: vw_CustomerOrderSummary

CREATE VIEW vw_CustomerOrderSummary AS
SELECT 
    c.CustomerID, 
    c.Name AS CustomerName, 
    COUNT(so.OrderID) AS TotalOrders, 
    SUM(so.TotalAmount) AS TotalAmountSpent, 
    MAX(so.OrderDate) AS LastOrderDate
FROM dbo.Customer c
LEFT JOIN dbo.SalesOrder so ON c.CustomerID = so.CustomerID
GROUP BY c.CustomerID, c.Name;

-- Q10. Stored Procedure: sp_GetSupplierSales

CREATE PROCEDURE sp_GetSupplierSales
    @SupplierID INT
AS
BEGIN
    SELECT SUM(sod.TotalAmount) AS TotalSalesAmount
    FROM dbo.SalesOrderDetail sod
    JOIN dbo.Product p ON sod.ProductID = p.ProductID
    WHERE p.ProductID IN (
        SELECT DISTINCT pod.ProductID 
        FROM dbo.PurchaseOrderDetail pod
        JOIN dbo.PurchaseOrder po ON pod.OrderID = po.OrderID
        WHERE po.SupplierID = @SupplierID
    );
END;