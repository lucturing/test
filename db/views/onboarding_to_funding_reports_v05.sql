SELECT
  (u.created_at AT TIME ZONE 'UTC' AT TIME ZONE 'EST')::timestamp(6) AS created_at,
  u.id AS user_id,
  COUNT(app.id) > 0 AS account_app_exists,
  COUNT(app.id) FILTER (WHERE app.status = 'approved') > 0 AS app_approved,
  COUNT(a.id) FILTER (WHERE a.closed_at IS NOT NULL) AS account_closed_count,
  COUNT(a.id) FILTER (WHERE a.initially_funded_at IS NOT NULL) > 0 AS account_funded,
  MIN(a.first_transfer_scheduled_at) AS first_transfer_scheduled_at,
  SUM(a.last_available_balance) AS account_balances,
  COUNT(app.id) FILTER (WHERE invite.sent) > 0 AS invite_sent,
  COUNT(app.id) FILTER (WHERE invite.claimed) > 0 AS invite_claimed
FROM
  users u
  LEFT JOIN team_memberships tm ON tm.user_id = u.id
  LEFT JOIN teams t ON tm.team_id = t.id
  LEFT JOIN account_applications app ON app.user_ids @> ARRAY[u.id]::text[]
  LEFT JOIN accounts a ON a.id = account_id
  LEFT JOIN (
    SELECT
      u.id AS user_id,
      COUNT(ae_invited.id) > 0 AS sent,
      COUNT(ae_claimed.id) > 0 AS claimed
    FROM users u
    LEFT JOIN relationships r ON r.user_ids @> ARRAY[u.id]::TEXT[]
    LEFT JOIN analytics_events ae_invited 
      ON u.id = ae_invited.user_id AND ae_invited.name = 'partner-invite-sent'
    LEFT JOIN analytics_events ae_claimed 
      ON r.user_ids @> ARRAY[ae_claimed.user_id]::TEXT[]
      AND ae_claimed.name = 'sign-up' 
      AND ae_claimed.data ->> 'path' = 'invite'
      GROUP BY u.id
  ) invite ON invite.user_id = u.id
WHERE
  u.user_type = 'primary'
  AND app.archived_at IS NULL
GROUP BY
  u.id