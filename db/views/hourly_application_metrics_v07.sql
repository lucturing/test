WITH raw_numbers AS (
  SELECT
    date_trunc('hour', u_data.created_at) AS "Application Started",
    COUNT(user_id) AS "App Starts",
    COUNT(user_id) FILTER (WHERE account_app_exists IS TRUE) AS "App Submits",
    COUNT(user_id) FILTER (WHERE app_approved IS TRUE) AS "Account opens",
    SUM(account_closed_count) AS "Accounts closed",
    COUNT(user_id) FILTER (WHERE first_transfer_scheduled_at IS NOT NULL OR account_funded) AS "Initiated Funding",
    COUNT(user_id) FILTER (WHERE first_transfer_scheduled_at - created_at < '2 days'::INTERVAL) AS "24 hour Initiated Funding",
    COUNT(user_id) FILTER (WHERE account_funded IS TRUE) AS "Funded",
    COUNT(user_id) FILTER (WHERE invite_sent IS TRUE) AS "Sent Invite",
    COUNT(user_id) FILTER (WHERE invite_claimed IS TRUE) AS "Claimed Invite",
    COUNT(user_id) FILTER (WHERE u_data.signup_modality = 'web') AS "Web Signups",
    COUNT(user_id) FILTER (WHERE u_data.signup_modality = 'android') AS "Android Signups",
    COUNT(user_id) FILTER (WHERE u_data.signup_modality = 'ios') AS "iOS Signups",
    COUNT(user_id) FILTER (WHERE u_data.signup_modality NOT IN ('web', 'android', 'ios')) AS "Other Signups",
    COUNT(user_id) FILTER (WHERE u_data.partner_signup_flow = 'pass-the-phone') AS "Pass the Phone Flow",
    COUNT(user_id) FILTER (WHERE u_data.partner_signup_flow = 'invite') AS "Invite Flow",
    COUNT(user_id) FILTER (WHERE u_data.partner_signup_flow NOT IN ('pass-the-phone', 'invite')) AS "Other Flow"
  FROM onboarding_to_funding_reports u_data 
  GROUP BY "Application Started"
)
SELECT 
    *,
    "App Submits"::FLOAT / "App Starts" AS "Registration %",
    CASE 
        WHEN "App Submits" = 0 THEN 0
        ELSE "Account opens"::FLOAT / "App Submits"
    END AS "Approval %",
    CASE 
        WHEN "Account opens" = 0 THEN 0
        ELSE "Funded"::FLOAT / "Account opens"
    END AS "Funded %",
    CASE 
        WHEN "Account opens" = 0 THEN 0
        ELSE "Initiated Funding"::FLOAT / "Account opens"
    END AS "Initiated Fund %",
    CASE 
        WHEN "Account opens" = 0 THEN 0
        ELSE "24 hour Initiated Funding"::FLOAT / "Account opens"
    END AS "24 Hours Initiated Fund %",
    "Account opens"::FLOAT / "App Starts" AS "Start to approved conversion %",
    "Sent Invite"::FLOAT / "App Starts" AS "Sent Invite %",
    CASE 
        WHEN "Sent Invite" = 0 THEN 0
        ELSE "Claimed Invite"::FLOAT / "Sent Invite" 
    END AS "Claimed Invite (from sent) %",
    CASE
        WHEN "App Submits" = 0 THEN 0
        ELSE "Claimed Invite"::FLOAT / "App Submits" 
    END AS "Claimed Invite (from app submit) %"
FROM raw_numbers
ORDER BY "Application Started" DESC;
