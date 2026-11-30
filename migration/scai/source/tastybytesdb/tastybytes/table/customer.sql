USE TastyBytesDB;
GO
CREATE TABLE TastyBytes.Customer (

    CustomerID int IDENTITY(1,1) NOT NULL, 
    CustomerGUID uniqueidentifier NOT NULL CONSTRAINT [DF__Customer__Custom__03F0984C] DEFAULT (newid()), 
    FirstName nvarchar(100) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL, 
    LastName nvarchar(100) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL, 
    Email varchar(255) COLLATE SQL_Latin1_General_CP1_CI_AS NULL, 
    PhoneNumber varchar(20) COLLATE SQL_Latin1_General_CP1_CI_AS NULL, 
    PreferredCityID int NULL, 
    LoyaltyPoints int NOT NULL CONSTRAINT [DF__Customer__Loyalt__04E4BC85] DEFAULT ((0)), 
    MemberSince date NOT NULL CONSTRAINT [DF__Customer__Member__05D8E0BE] DEFAULT (getdate()), 
    IsActive bit NOT NULL CONSTRAINT [DF__Customer__IsActi__06CD04F7] DEFAULT ((1)), 
    CreatedAt datetime NOT NULL CONSTRAINT [DF__Customer__Create__07C12930] DEFAULT (getdate()), 
    ModifiedAt datetime NULL
)