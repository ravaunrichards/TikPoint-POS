Alter TABLE Register


Add if not exists CompanyNumber VarChar(10),
Add if not exists BranchNumber VarChar(10),

Drop if exists StationName, 
Drop if exists StationSerial, 

Add if not exists NumberOfStations Integer,


Redefine CompanyNumber VarChar(20),
Redefine BranchNumber VarChar(20),