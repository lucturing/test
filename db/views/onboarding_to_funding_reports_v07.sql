SELECT
  (u.created_at AT TIME ZONE 'UTC' AT TIME ZONE 'America/New_York')::timestamp(6) AS created_at,
  u.id AS user_id,
  COUNT(app.id) > 0 AS account_app_exists,
  COUNT(app.id) FILTER (WHERE app.status = 'approved') > 0 AS app_approved,
  COUNT(a.id) FILTER (WHERE a.closed_at IS NOT NULL) AS account_closed_count,
  COUNT(a.id) FILTER (WHERE a.initially_funded_at IS NOT NULL) > 0 AS account_funded,
  MIN(a.first_transfer_scheduled_at) AS first_transfer_scheduled_at,
  SUM(a.last_available_balance) AS account_balances,
  user_ap.invited_partner_at IS NOT NULL AS invite_sent,
  COUNT(partner_ap.id) FILTER (WHERE partner_ap.claimed_invitation_at IS NOT NULL) > 0 AS invite_claimed,
  user_ap.signup_modality,
  array_to_string(array_agg(partner_ap.signup_flow),', ') AS partner_signup_flow,
  user_ap.signup_flow
FROM
  users u
  LEFT JOIN team_memberships tm ON tm.user_id = u.id
  LEFT JOIN teams t ON tm.team_id = t.id
  LEFT JOIN relationships r ON r.user_ids @> ARRAY[u.id]::TEXT[]
  LEFT JOIN account_applications app ON app.user_ids @> ARRAY[u.id]::text[]
  LEFT JOIN accounts a ON a.id = account_id
  LEFT JOIN analytics_profiles user_ap ON u.id = user_ap.user_id
  LEFT JOIN analytics_profiles partner_ap ON r.user_ids @> ARRAY[partner_ap.user_id]::TEXT[] AND partner_ap.user_id != u.id
WHERE
  u.user_type = 'primary'
  AND app.archived_at IS NULL
GROUP BY
  u.id, user_ap.id
