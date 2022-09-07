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
    COALESCE(tx.bank_timestamp, bp.due_date) AS "date",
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
-- All bills should have at least one bill payment, but using a left join just in case that's not true in the future
LEFT JOIN bill_payments bp ON bp.bill_id = b.id
-- If this bill has ever had an associated subaccount, we want to get TXes that are tagged to it
LEFT JOIN subaccounts s ON s.bill_id = b.id AND s.type = 'BillReserve'
-- Find transactions associated to either the bill's payments or its subaccount
LEFT JOIN trans tx ON bp.id = tx.bill_payment_id OR tx.subaccount_id = s.id
-- Only return transactions and skipped bill payments
WHERE (tx.id IS NOT NULL OR bp.status = 'skipped')
-- Ordering by most recent first.
ORDER BY "date" DESC