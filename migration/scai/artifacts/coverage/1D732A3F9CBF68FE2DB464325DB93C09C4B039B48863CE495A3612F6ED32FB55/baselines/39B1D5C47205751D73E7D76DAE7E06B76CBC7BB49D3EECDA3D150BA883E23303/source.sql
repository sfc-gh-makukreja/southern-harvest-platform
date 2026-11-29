USE TastyBytesDB;
GO
CREATE TABLE TastyBytes.Menu (

    MenuID int IDENTITY(1,1) NOT NULL, 
    MenuName nvarchar(200) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL, 
    TruckID int NOT NULL, 
    CuisineType nvarchar(100) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL, 
    MenuDescription ntext COLLATE SQL_Latin1_General_CP1_CI_AS NULL, 
    BasePriceTier money NOT NULL CONSTRAINT [DF__Menu__BasePriceT__7A672E12] DEFAULT ((0.00)), 
    IsSeasonalMenu bit NOT NULL CONSTRAINT [DF__Menu__IsSeasonal__7B5B524B] DEFAULT ((0)), 
    EffectiveFrom date NOT NULL CONSTRAINT [DF__Menu__EffectiveF__7C4F7684] DEFAULT (getdate()), 
    EffectiveTo date NULL, 
    CreatedAt datetime NOT NULL CONSTRAINT [DF__Menu__CreatedAt__7D439ABD] DEFAULT (getdate())
)