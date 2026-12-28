Alter TABLE InvoiceStatus

Add if not exists "HoursBetwwenInvoiceAndView" INTEGER,
Add if not exists DoorViewedDateTime TIMESTAMP,
Add if not exists DoubleViewed BOOLEAN,