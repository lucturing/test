module Counterparties
  class PlaidTxInitJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      false

      # cp = Counterparty.find_by(id:)
      # PlaidApi::Transactions
      #   .new(keyset: cp.plaid_client)
      #   .get(
      #     access_token: cp.plaid_access_token,
      #     account_id: cp.plaid_account_id,
      #     to: Date.today,
      #     from: 2.days.ago # arbitrary
      #   )
    rescue Plaid::ApiError => e
      error = PlaidApi::ApiError.new(error: e)
      if error.not_ready? || error.product_not_supported? || error.invalid_id? || error.consent_required?
        return true
      end

      raise e
    end
  end
end
