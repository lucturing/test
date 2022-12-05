# Onboarding
User.where('seen_ftes @> ?', '{onboardingConfetti}').update_all(<<~SQL)
    seen_ftes = array_cat(seen_ftes, new_ftes)
  FROM (
    SELECT 
      user_id,
      array_agg('onboardingConfetti-' || ao.account_id) AS new_ftes
    FROM account_ownerships ao
    GROUP BY user_id
  ) ao
  WHERE ao.user_id = users.id
  SQL

# Funding
User.where('seen_ftes @> ?', '{funding}').update_all(<<~SQL)
  seen_ftes = array_cat(seen_ftes, new_ftes)
FROM (
  SELECT 
    user_id,
    array_agg('funding-' || ao.account_id) AS new_ftes
  FROM account_ownerships ao
  GROUP BY user_id
) ao
WHERE ao.user_id = users.id
SQL
