# We're sticking to this month's traces for now
# to keep the query from getting too large. We only
# need this currently to avoid double-refunding ATM
# fees for VIPs

# First, backfill account ID on traces
# that have a transaction associated with them
Trace
  .where(created_at: Time.current.beginning_of_month..Time.current)
  .where(account_id: nil).update_all(
    <<~SQL
      account_id = found_account.id
        FROM (
          SELECT
            tx.account_id AS id
          FROM traces
          LEFT JOIN LATERAL (
            SELECT
              account_id
            FROM trans
            WHERE trans.external_trace_id = traces.trace_id
            LIMIT 1
          ) AS tx  ON true
      ) AS found_account
    SQL
  )
# Next, backfill account ID on traces
# that have a card event associated with them
# but no TX
Trace
  .where(created_at: Time.current.beginning_of_month..Time.current)
  .where(account_id: nil).update_all(
    <<~SQL
      account_id = found_account.id
        FROM (
          SELECT
            card.account_id AS id
          FROM traces
          LEFT JOIN LATERAL (
            SELECT account_id
            FROM cards
            JOIN card_events
              ON card_events.card_id = cards.id
              AND traces.trace_id = card_events.trace_id
            LIMIT 1
        ) AS card ON true
      ) AS found_account
    SQL
  )
