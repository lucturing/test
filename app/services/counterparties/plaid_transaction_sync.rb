module Counterparties
  class PlaidTransactionSync
    BUFFER_DAYS = 2

    attr_reader :counterparty, :transactions, :full_set

    delegate :id,
             :plaid_access_token,
             :plaid_account_id,
             :plaid_client,
             :plaid_status,
             :plaid_data_first_load_at,
             to: :counterparty

    def initialize(counterparty:, full_set: false)
      @counterparty = counterparty
      @full_set = full_set
    end

    def process
      return false unless counterparty.plaid_access_token
      if !plaid_status || plaid_status.in?(%w[not_ready unknown retry])
        update_plaid_status
      end

      if plaid_status == 'ready'
        upsert_transactions
      elsif plaid_status.in?(%w[not_ready unknown retry])
        Counterparties::PlaidTransactionSyncJob
          .set(wait_until: 2.minutes.from_now)
          .perform_later(id: id)
      end
    end

    def update_plaid_status
      counterparty.update(
        plaid_status: client.product_status(access_token: plaid_access_token)
      )
    end

    def upsert_transactions
      @transactions =
        upstream_transactions.map do |tx_data|
          ExternalTransactions::Upserter.new(
            source: counterparty,
            data: tx_data
          ).process
        end
      update_data_loaded if transactions.present? && !plaid_data_first_load_at
    end

    def update_data_loaded
      counterparty.update(
        plaid_data_first_load_at: Time.current,
        plaid_supported_products:
          if client.supported_products.nil?
            counterparty.plaid_supported_products
          else
            client.supported_products
          end
      )
      if counterparty.external_keys.present?
        Fraud::CounterpartySyncJob.perform_later(id: id)
      end
    end

    def upstream_transactions
      @upstream_transactions ||=
        client.get(
          access_token: plaid_access_token,
          account_id: plaid_account_id,
          from: from_time,
          to: to_time
        )
    end

    def from_time
      @from_time ||=
        if counterparty.external_transactions.present? && !full_set
          (
            counterparty.external_transactions.order(:date).last.date -
              BUFFER_DAYS
          ).beginning_of_day
        else
          2.years.ago.beginning_of_day
        end
    end

    def to_time
      Time.current
    end

    def client
      @client ||= PlaidApi::Transactions.new(keyset: plaid_client)
    end
  end
end
