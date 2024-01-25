Trace.update_all(<<~SQL)
fraud_risk_score = CASE 
  WHEN scores.rce_fraud_risk_score IS NOT NULL THEN scores.rce_fraud_risk_score::integer
  ELSE NULL
END
FROM (
  SELECT 
    ce.trace_id,
    MAX(
      rce.raw_response -> 'networkdata' -> 'fraud' -> 'network' ->> 'transaction_risk_score'
    ) AS rce_fraud_risk_score
  FROM card_events ce
  JOIN raw_card_events rce ON rce.card_event_id = ce.id
  GROUP BY ce.trace_id
) scores
WHERE scores.trace_id = traces.trace_id;
SQL

aos =
  AccountOwnership
    .where(tx_risk_last_1: nil)
    .joins(:account)
    .merge(Account.open.where.not(first_transaction_at: nil))

aos
  .find_in_batches(batch_size: 100)
  .with_index do |batch, i|
    puts "Processing batch #{i} of #{batch.size} account ownerships"
    batch.each do |ao|
      AccountOwnerships::FraudCalculationJob.perform_later(
        user_id: ao.user_id,
        account_id: ao.account_id
      )
    end
    sleep 2
  end
