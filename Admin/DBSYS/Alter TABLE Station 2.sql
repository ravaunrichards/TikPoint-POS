Alter TABLE Station

Drop if exists Status,
Drop if exists LastUser,

Add if not exists    "StationName" VARCHAR(30),
Add if not exists    "FirstDateTime" TIMESTAMP,
Add if not exists    "FirstUser" VARCHAR(30),
Add if not exists    "FirstUserAccessGroup" VARCHAR(30),

Add if not exists    "SerialNumber" VARCHAR(30),
