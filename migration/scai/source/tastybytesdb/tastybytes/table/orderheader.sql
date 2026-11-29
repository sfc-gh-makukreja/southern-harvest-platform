USE TastyBytesDB;
GO
CREATE TABLE TastyBytes.OrderHeader (

    OrderID int IDENTITY(1,1) NOT NULL, 
    CustomerID int NOT NULL, 
    TruckID int NOT NULL, 
    OrderDate datetime NOT NULL CONSTRAINT [DF__OrderHead__Order__09A971A2] DEFAULT (getdate()), 
    CompletedAt datetime NULL, 
    OrderStatus varchar(20) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL CONSTRAINT [DF__OrderHead__Order__0A9D95DB] DEFAULT ('Pending'), 
    TotalAmount money NOT NULL CONSTRAINT [DF__OrderHead__Total__0B91BA14] DEFAULT ((0.00)), 
    TipAmount money NULL CONSTRAINT [DF__OrderHead__TipAm__0C85DE4D] DEFAULT ((0.00)), 
    PaymentMethod varchar(30) COLLATE SQL_Latin1_General_CP1_CI_AS NULL, 
    OrderNotes nvarchar(500) COLLATE SQL_Latin1_General_CP1_CI_AS NULL, 
    CreatedAt datetime NOT NULL CONSTRAINT [DF__OrderHead__Creat__0D7A0286] DEFAULT (getdate()), 
    ModifiedAt datetime NULL
)