module Fraud
  class CounterpartySyncJob < ActiveJob::Base
    queue_as :low
    attr_reader :id

    def perform(id: nil)
      @id = id
      if cp.present?
        Fraud::CounterpartySync.new(
          counterparty: cp,
          full_sync: cp.sardine_initially_synced_at.blank?
        ).process
      else
        Fraud::CounterpartySync.enqueue_pending
      end
    rescue Plaid::ApiError => e
      error = PlaidApi::ApiError.new(error: e)
      if plaid_client.unlink_error_codes.include?(error.error_code) ||
           error.item_removed?
        cp.flag_unlinked if cp.linked?
      elsif error.not_ready? || error.limited?
        raise(
          SafeJobRetryError,
          "Counterparty ##{cp.id} has plaid_status #{cp.plaid_status}, retrying"
        )
      else
        raise e
      end
    end

    def cp
      return nil if id.nil?
      @cp = Counterparty.find_by(id: id)
    end

    def plaid_status
      PlaidApi::Transactions
        .new(keyset: cp.plaid_client)
        .product_status(access_token: cp.plaid_access_token)
    end

    def plaid_client
      @plaid_client ||= PlaidApi::Base.new(keyset: cp.plaid_client)
    end
  end
end
