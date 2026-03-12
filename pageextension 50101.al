pageextension 50101 PurchaseHeader extends "Purchase Order"
{
    layout
    {
        addlast(General)
        {
            field("Vendor Invoice Amount"; Rec."Vendor Invoice Amount")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the total amount from the vendor invoice. The sum of included lines must match this amount.';

                trigger OnValidate()
                begin
                    ValidateVendorInvoiceTotal();
                end;
            }
        }
    }



    local procedure ValidateVendorInvoiceTotal()
    var
        PurchLine: Record "Purchase Line";
        PurchHeader: Record "Purchase Header";
        Currency: Record Currency;
        GLSetup: Record "General Ledger Setup";
        LinesTotal: Decimal;
        PerUnitNet: Decimal;
        Rnd: Decimal;
        Breakdown: Text[8192]; // keep for verification; remove later
        AmtThisRun: Decimal;
    begin
        // Determine rounding precision (document currency first, then G/L)
        if PurchHeader.Get(Rec."Document Type", Rec."No.") then
            if PurchHeader."Currency Code" <> '' then
                if Currency.Get(PurchHeader."Currency Code") then
                    Rnd := Currency."Amount Rounding Precision";
        if Rnd = 0 then begin
            GLSetup.Get();
            Rnd := GLSetup."Amount Rounding Precision";
            if Rnd = 0 then
                Rnd := 0.01;
        end;

        LinesTotal := 0;

        PurchLine.Reset();
        PurchLine.SetRange("Document Type", Rec."Document Type");
        PurchLine.SetRange("Document No.", Rec."No.");
        PurchLine.SetFilter("Qty. to Invoice", '<>0'); // only lines being invoiced now
                                                       // Optional: include only Items
                                                       // PurchLine.SetRange(Type, PurchLine.Type::Item);

        if PurchLine.FindSet() then
            repeat
                // Compute per-unit NET from Direct Unit Cost and Line Discount %
                PerUnitNet :=
                    PurchLine."Direct Unit Cost" *
                    (1 - PurchLine."Line Discount %" / 100);

                AmtThisRun := Round(PerUnitNet * PurchLine."Qty. to Invoice", Rnd, '=');
                LinesTotal += AmtThisRun;

                // Debug (so we can confirm the numbers match expectations)
                Breakdown += StrSubstNo(
                    'Ln %1 | No=%2 | Qty=%3 | QtyToInv=%4 | DUC=%5 | Disc%%=%6 | PerUnitNet=%7 | ThisRun=%8\',
                    PurchLine."Line No.", PurchLine."No.",
                    Format(PurchLine.Quantity),
                    Format(PurchLine."Qty. to Invoice"),
                    Format(PurchLine."Direct Unit Cost"),
                    Format(PurchLine."Line Discount %"),
                    Format(PerUnitNet),
                    Format(AmtThisRun)
                );
            until PurchLine.Next() = 0;

        LinesTotal := Round(LinesTotal, Rnd, '=');

        // STRICT comparison (no variance)
        if LinesTotal <> Round(Rec."Vendor Invoice Amount", Rnd, '=') then
            Error(
              'Mismatch (Excl. VAT). Lines included this invoice:\%1Total (net) this run: %2 <> Vendor Invoice Amount: %3',
              Breakdown, LinesTotal, Round(Rec."Vendor Invoice Amount", Rnd, '=')
            );
    end;


}