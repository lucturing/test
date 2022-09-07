-- Get an ordered, paginatable list of transactions related to a bill & any skipped payments
SELECT
    b.id AS bill_id,
    bp.id AS bill_payment_id,
    tx.id AS tran_id,
    -- Give priority to the transaction over the BP
    COALESCE(tx.id, bp.id) AS "id",
    CASE 
        WHEN tx.id IS NULL THEN 'bill_payment' 
        ELSE 'transaction'
    END AS item_type,
    COALESCE(tx.name, b.name) AS "name",
    COALESCE(tx.occurred_at, bp.due_date) AS "date",
    CASE 
        WHEN tx.id IS NOT NULL THEN (
            CASE WHEN tx.pending IS TRUE THEN 'pending' ELSE 'posted' END
        )
        ELSE bp.status 
    END AS "status",
    COALESCE(tx.amount_in_cents, bp.amount_in_cents) AS "amount_in_cents",
    -- Transaction-specific fields
    tx.category_id AS category_id,
    tx.owner_id AS owner_id,
    tx.subaccount_id
FROM bills b
-- If this bill has ever had an associated subaccount, we want to get TXes that are tagged to it
LEFT JOIN subaccounts s ON s.bill_id = b.id AND s.type = 'BillReserve'
-- Find transactions associated to either the bill's payments or its subaccount
LEFT JOIN LATERAL (
    SELECT 
      t.*
    FROM trans t
    LEFT JOIN bill_payments tx_bp ON tx_bp.id = t.bill_payment_id
    WHERE tx_bp.bill_id = b.id OR t.subaccount_id = s.id
) tx ON TRUE
-- Only return skipped bill payments alongside transactions
LEFT JOIN bill_payments bp 
    ON bp.bill_id = b.id 
    AND tx.bill_payment_id != bp.id 
    AND bp.status = 'skipped'
-- Ordering by most recent first.
ORDER BY "date" DESC