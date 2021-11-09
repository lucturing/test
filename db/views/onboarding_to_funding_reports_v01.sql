SELECT
  u.created_at,
  u.id AS user_id,
  t.id AS team_id,
  app.id AS app_id,
  a.id AS account_id,
  app.status AS app_status,
  a.closed_at IS NOT NULL AS account_closed,
  a.initially_funded_at IS NOT NULL AS account_funded,
  MIN(xfer.id) AS first_credit_xfer_id,
  SUM (a.last_available_balance) AS account_balances
FROM
  users u
  LEFT JOIN team_memberships tm ON tm.user_id = u.id
  LEFT JOIN teams t ON tm.team_id = t.id
  LEFT JOIN account_applications app ON app.user_ids @> ARRAY[u.id]::text[]
  LEFT JOIN accounts a ON a.id = account_id
  LEFT JOIN transfers xfer ON xfer.to_id = a.id
  AND xfer.to_type = 'Account'
  AND xfer.amount_in_cents > 100
WHERE
  u.user_type = 'primary'
  AND app.archived_at IS NULL
  AND a.closed_at IS NULL
GROUP BY
  u.id,
  t.id,
  app.id,
  a.id