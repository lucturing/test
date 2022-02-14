headers = %w[id success notes]
sardine = Vault::Client.new(context: nil).sardine_bank_api

results =
  CSV.generate do |csv|
    csv << headers
    Counterparty
      .where(
        'sardine_initially_synced_at <= ?',
        Date.parse('Jan 12, 2022').end_of_day
      )
      .plaid
      .where.not(plaid_client: nil)
      .where(linked: true)
      .order(created_at: :desc)
      .limit(2)
      .all
      .each do |cp|
        begin
          identity_data =
            PlaidApi::Base
              .new(keyset: cp.plaid_client)
              .identity_api
              .get(cp.plaid_access_token)

          if identity_data.to_h.blank?
            csv << [cp.id, false, 'Could not load Plaid data']
            next
          end

          resp =
            sardine.submit_plaid_transaction_data(
              params: {
                user_id: cp.creator_id.to_s,
                session_key: cp.creator.universal_id,
                id: cp.plaid_account_id,
                balance: cp.last_current_balance,
                account_type: Fraud::AccountTypes.coerce(cp.account_type),
                balanceCurrencyCode: 'USD',
                identity: identity_data
              }
            )
          if resp.success?
            csv << [cp.id, true, resp.data&.to_h&.to_json]
          else
            csv << [cp.id, false, resp.data&.to_h&.to_json]
          end
        rescue StandardError => e
          csv << [cp.id, false, e.to_s]
        end
      end
  end
puts results
