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
