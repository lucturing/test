module PlaidApi
  class ApiError < Base
    attr_accessor :error

    def initialize(error:)
      @error = error
    end

    def limited?
      error&.error_code.to_s.in?(
        %w[TRANSACTIONS_LIMIT ACCOUNTS_LIMIT WEBHOOK_UPDATE_LIMIT BALANCE_LIMIT]
      )
    end

    def invalid_id?
      error&.error_code.to_s == 'INVALID_ACCOUNT_ID'
    end

    def not_ready?
      error&.error_code.to_s == 'PRODUCT_NOT_READY'
    end

    def plaid_server_error?
      error&.error_code.to_s == 'INTERNAL_SERVER_ERROR'
    end

    def institution_offline?
      error&.error_code.to_s == 'INSTITUTION_NOT_RESPONDING'
    end

    def item_removed?
      error&.error_code.to_s == 'ITEM_NOT_FOUND'
    end
  end
end
