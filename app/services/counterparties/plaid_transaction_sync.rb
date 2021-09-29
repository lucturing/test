module Counterparties
  class PlaidTransactionSync
    BUFFER_DAYS = 2

    attr_reader :counterparty, :transactions

    delegate :plaid_access_token,
             :plaid_account_id,
             :plaid_client,
             :plaid_transactions_product_ready,
             :plaid_data_first_load_at,
             to: :counterparty

    def initialize(counterparty:)
      @counterparty = counterparty
    end

    def process
      check_if_product_is_ready unless plaid_transactions_product_ready

      @transactions =
        upstream_transactions.map do |tx_data|
          ExternalTransactions::Upserter.new(
            source: counterparty,
            data: tx_data
          ).process
        end
      if transactions.present? && !plaid_data_first_load_at
        counterparty.update(plaid_data_first_load_at: Time.current)
      end
    end

    def wait_until_product_ready; end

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
        if counterparty.external_transactions.present?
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
