module Fraud
  class CounterpartySync
    class << self
      def enqueue_pending
        Counterparty
          .plaid
          .where(sardine_initially_synced_at: nil)
          .where.not(plaid_data_first_load_at: nil)
          .pluck(:id)
          .map { |id| Fraud::CounterpartySyncJob.perform_later(id: id) }
      end
    end

    attr_reader :counterparty, :full_sync

    def initialize(counterparty:, full_sync: false)
      @counterparty = counterparty
      @full_sync = full_sync
    end

    # Sardine additionally wants
    # auth info (sending)
    # balance data
    # identity data
    # transaction response.
    # balance data should be sent async when we do a counterparty update job. auth, identity and transactions just need sent once

    def process
      return unless counterparty.plaid?

      unless counterparty.external_keys.present?
        counterparty.update(sardine_status: 'ach_data_required')
        return false
      end

      unless ach_data && ach_data['account_number'] &&
               ach_data['routing_number']
        counterparty.update(sardine_status: 'ach_data_not_available')
        return false
      end

      get_tx_data do |tx_data|
        response =
          client.submit_plaid_transaction_data(
            params: {
              user_id: counterparty.creator_id.to_s,
              session_key: counterparty.creator.universal_id,
              id: counterparty.plaid_account_id,
              balance: counterparty.last_current_balance,
              account_number: ach_data['account_number'],
              routing_number: ach_data['routing_number'],
              account_type:
                Fraud::AccountTypes.coerce(
                  ach_data['account_type'] || 'checking'
                ),
              balanceCurrencyCode: 'USD',
              transactions: tx_data.to_h,
              auth: auth_data,
              balances: balance_data,
              identity: identity_data
            }
          )

        if response&.data&.status == 'Success'
          counterparty.update(
            sardine_initially_synced_at:
              counterparty.sardine_initially_synced_at || Time.current,
            sardine_synced_at: Time.current,
            sardine_status: 'complete'
          )
        else
          ErrorLog.create(
            location: "#{self.class}#process",
            source: counterparty,
            message: 'Received error from Sardine bank/transactions API',
            data: {
              error: response.to_h
            }
          )
          counterparty.update(sardine_status: 'failed')
        end
      end
    end

    private

    def get_tx_data
      from = full_sync ? 2.years.ago : 2.days.ago
      to = Time.current
      params = [
        counterparty.plaid_access_token,
        from,
        to,
        { offset: 0, count: 100, account_ids: [counterparty.plaid_account_id] }
      ]
      data = transactions_client.fetch(params)
      tx_total_count = data.total_transactions
      tx_count = data.transactions.count
      yield data
      while tx_count < tx_total_count
        params = [
          counterparty.plaid_access_token,
          from,
          to,
          {
            offset: tx_count,
            count: 100,
            account_ids: [counterparty.plaid_account_id]
          }
        ]
        data = transactions_client.fetch(params)
        tx_count += data.transactions.count
        yield data
      end
    end

    def transactions_client
      @transactions_client ||=
        PlaidApi::Transactions.new(keyset: counterparty.plaid_client)
    end

    def ach_data
      return @ach_data if @ach_data
      tp_token = counterparty.external_keys.fbo.last&.token
      return nil unless tp_token
      response =
        Vault::Client
          .new(context: Vault::Client::TP_FBO_KEY)
          .counterparty_api
          .get(id: tp_token)
      @ach_data = response&.data&.ach
    end

    def client
      Vault::Client.new(context: nil).sardine_bank_api
    end

    def auth_data
      return nil unless full_sync

      @auth_data ||=
        PlaidApi::Auth
          .new(keyset: counterparty.plaid_client)
          .retrieve(access_token: counterparty.plaid_access_token)
    end

    def balance_data
      @balance_data ||=
        PlaidApi::Balances
          .new(counterparty: counterparty, realtime_balances: full_sync)
          .fetch
          &.to_h
          &.with_indifferent_access
    end

    def identity_data
      return nil unless full_sync

      @identity_data ||=
        {
          accounts:
            PlaidApi::Identity.new(
              token: counterparty.plaid_access_token,
              keyset: counterparty.plaid_client
            ).fetch
        }
    end
  end
end
