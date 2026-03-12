tableextension 50100 VendorInvoiceExt extends "Purchase Header"
{
    fields
    {
        field(50100; "Vendor Invoice Amount1"; Decimal)
        {
            Caption = 'Vendor Invoice Amount';
            DataClassification = ToBeClassified;

            trigger OnValidate()
            begin
                // Validate if vendor total matches the system calculated total
                CalcFields(Amount);
                if "Vendor Invoice Amount1" <> Amount then
                    Message('Warning: Vendor amount (%1) does not match PO amount (%2).', "Vendor Invoice Amount1", Amount)
                else
                    Message('Amounts match.');
            end;
        }
    }
}
