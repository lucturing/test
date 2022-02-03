puts 'Re-syncing counterparties to Plaid created before Jan 12, 2022'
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
      .where.not(plaid_client: nil)
      .where.not(plaid_access_token: nil)
      .order(created_at: :desc)
      .all
      .each do |cp|
        begin
          auth_data =
            begin
              PlaidApi::Auth
                .new(keyset: cp.plaid_client)
                .retrieve(access_token: cp.plaid_access_token)
            end

          if auth_data.to_h.blank? || auth_data.accounts.blank?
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
                auth: auth_data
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
