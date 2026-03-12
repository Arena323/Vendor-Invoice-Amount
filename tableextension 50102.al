tableextension 50102 PurchaseHeaderExt1 extends "Purchase Header"
{
    fields
    {
        field(50102; "Vendor Invoice Amount"; Decimal)
        {
            DataClassification = CustomerContent;
        }
    }
}