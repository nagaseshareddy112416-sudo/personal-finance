-- Personal Finance Management Database Schema
-- Target Database: SQL Server (FinanceDb)

IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = N'FinanceDb')
BEGIN
    CREATE DATABASE FinanceDb;
END
GO

USE FinanceDb;
GO

-- 1. Incomes Table
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Incomes')
BEGIN
    CREATE TABLE Incomes (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        Source NVARCHAR(100) NOT NULL,
        Amount DECIMAL(18,2) NOT NULL,
        Date DATETIME2 NOT NULL,
        Description NVARCHAR(250) NULL,
        CreatedAt DATETIME2 NOT NULL DEFAULT GETDATE()
    );
END
GO

-- 2. Expenses Table
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Expenses')
BEGIN
    CREATE TABLE Expenses (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        Name NVARCHAR(150) NOT NULL,
        Category NVARCHAR(50) NOT NULL,
        Amount DECIMAL(18,2) NOT NULL,
        Date DATETIME2 NOT NULL,
        PaymentMethod NVARCHAR(50) NOT NULL,
        Notes NVARCHAR(250) NULL,
        CreatedAt DATETIME2 NOT NULL DEFAULT GETDATE()
    );
END
GO

-- 3. Loans / Existing EMIs Table
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Loans')
BEGIN
    CREATE TABLE Loans (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        Title NVARCHAR(100) NOT NULL,
        PrincipalAmount DECIMAL(18,2) NOT NULL,
        AnnualInterestRate DECIMAL(5,2) NOT NULL,
        TenureMonths INT NOT NULL,
        MonthlyEmi DECIMAL(18,2) NOT NULL,
        TotalInterest DECIMAL(18,2) NOT NULL,
        TotalRepayment DECIMAL(18,2) NOT NULL,
        StartDate DATETIME2 NOT NULL,
        IsActive BIT NOT NULL DEFAULT 1,
        CreatedAt DATETIME2 NOT NULL DEFAULT GETDATE()
    );
END
GO

-- 4. Purchase Plans Table
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'PurchasePlans')
BEGIN
    CREATE TABLE PurchasePlans (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        ItemType NVARCHAR(50) NOT NULL, -- Bike, Car, House, Land, Custom
        ItemName NVARCHAR(100) NOT NULL,
        TargetAmount DECIMAL(18,2) NOT NULL,
        DownPaymentPercentage DECIMAL(5,2) NOT NULL,
        DownPaymentAmount DECIMAL(18,2) NOT NULL,
        TargetMonths INT NOT NULL,
        MonthlySavingsRequired DECIMAL(18,2) NOT NULL,
        EstimatedLoanAmount DECIMAL(18,2) NOT NULL,
        LoanTenureYears INT NOT NULL,
        AnnualInterestRate DECIMAL(5,2) NOT NULL,
        EstimatedEmi DECIMAL(18,2) NOT NULL,
        CreatedAt DATETIME2 NOT NULL DEFAULT GETDATE()
    );
END
GO

