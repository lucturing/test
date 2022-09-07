SELECT * FROM (
    SELECT
        b.id AS bill_id,
        tx.bill_payment_id AS bill_payment_id,
        tx.id AS tran_id,
        -- Give priority to the transaction over the BP
        tx.id AS "id", 
        'transaction' AS item_type,
        tx.name AS "name",
        tx.occurred_at AS "date",
        CASE WHEN tx.pending IS TRUE THEN 'pending' ELSE 'posted' END AS "status",
        tx.amount_in_cents AS "amount_in_cents",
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
    
    UNION 
    
    -- Only return skipped bill payments alongside transactions
    SELECT 
      b.id AS bill_id,
      bp.id AS bill_payment_id,
      NULL AS tran_id,
      bp.id AS id,
      'bill_payment' AS item_type,
      b.name AS "name",
      bp.due_date AS "date",
      bp.status AS "status",
      bp.amount_in_cents AS amount_in_cents,
      NULL AS category_id,
      bp.skipped_by_id AS owner_id,
      NULL AS subaccount_id
    FROM bills b
    INNER JOIN bill_payments bp ON bp.bill_id = b.id AND bp.status = 'skipped'
    ORDER BY "date" DESC
) history WHERE id IS NOT NULL