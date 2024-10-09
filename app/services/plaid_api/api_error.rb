module PlaidApi
  class ApiError < Base
    attr_accessor :error, :data

    def initialize(error:)
      @error = error
      @data = OpenStruct.new(error&.data)
    end

    def error_code
      @error_code ||= data.error_code.to_s
    end

    def message
      @message ||= data.error_message.to_s
    end

    def limited?
      error_code.in?(
        %w[TRANSACTIONS_LIMIT ACCOUNTS_LIMIT WEBHOOK_UPDATE_LIMIT BALANCE_LIMIT]
      )
    end

    def transfer_blocked?
      error_code == 'BANK_TRANSFER_ACCOUNT_BLOCKED'
    end

    def server_error?
      message&.include?('server returns an error')
    end

    def invalid?
      error_code == 'INVALID_REQUEST'
    end

    def unlinked?
      error_code == 'ITEM_LOGIN_REQUIRED'
    end

    def invalid_id?
      error_code == 'INVALID_ACCOUNT_ID'
    end

    def not_ready?
      error_code == 'PRODUCT_NOT_READY'
    end

    def plaid_server_error?
      error_code == 'INTERNAL_SERVER_ERROR'
    end

    def institution_offline?
      error_code == 'INSTITUTION_NOT_RESPONDING'
    end

    def product_not_supported?
      error_code == 'PRODUCTS_NOT_SUPPORTED'
    end

    def item_not_supported?
      error_code == 'ITEM_NOT_SUPPORTED'
    end

    def product_access_not_granted?
      error_code == 'ACCESS_NOT_GRANTED'
    end

    def institution_no_longer_supported?
      error_code == 'INSTITUTION_NO_LONGER_SUPPORTED'
    end

    def item_removed?
      error_code == 'ITEM_NOT_FOUND'
    end

    def credentials_dont_work?
      error_code == 'INSUFFICIENT_CREDENTIALS'
    end

    def invalid_access_token?
      error_code == 'INVALID_ACCESS_TOKEN'
    end

    def mfa_not_supported?
      error_code == 'MFA_NOT_SUPPORTED'
    end

    def no_accounts?
      error_code == 'NO_ACCOUNTS' || error_code == 'NO_AUTH_ACCOUNTS'
    end

    def consent_required?
      error_code == 'ADDITIONAL_CONSENT_REQUIRED'
    end
  end
end
