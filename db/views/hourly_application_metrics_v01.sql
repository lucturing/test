SELECT
  date_trunc('hour', u_data.created_at) AS "Application Started",
  COUNT(user_id) AS "App Starts",
  COUNT(app_id) AS "App Submits",
  COUNT(u_data.account_id) AS "Account opens",
  COUNT(u_data.account_id) FILTER (
    WHERE first_credit_xfer_id IS NOT NULL OR account_funded IS true
  ) AS "Initiated Funding",
  COUNT(u_data.account_id) FILTER (
    WHERE t.created_at - u_data.created_at < '2 days'::INTERVAL
  ) AS "24 hour Initiated Funding",
  COUNT(u_data.account_id) FILTER (WHERE account_funded IS true) AS "Funded",
  round(COUNT(app_id)::FLOAT / COUNT(user_id) * 100) AS "Registration %",
  CASE
    WHEN COUNT(app_id) = 0 THEN 0
    ELSE round(COUNT(u_data.account_id)::FLOAT / COUNT(app_id) * 100)
  END AS "Approval %",
  CASE
    WHEN COUNT(u_data.account_id) = 0 THEN 0
    ELSE round(COUNT(u_data.account_id) FILTER (WHERE first_credit_xfer_id IS NOT NULL OR account_funded IS true)::FLOAT / COUNT(u_data.account_id) * 100)
  END AS "Expected fund rate %",
  CASE
    WHEN COUNT(u_data.account_id) = 0 THEN 0
    ELSE round(COUNT(u_data.account_id) FILTER (WHERE t.created_at - u_data.created_at < '2 days'::INTERVAL)::FLOAT / COUNT(u_data.account_id) * 100)
  END AS "Expected 24 hour fund rate %",
  CASE
    WHEN COUNT(user_id) = 0 THEN 0
    ELSE round(COUNT(u_data.account_id)::FLOAT / COUNT(user_id) * 100)
  END AS "Start to approved conversion %"
FROM onboarding_to_funding_reports u_data 
LEFT JOIN transfers t ON t.id = first_credit_xfer_id
GROUP BY "Application Started" ORDER BY "Application Started" DESC
