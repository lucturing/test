module Accounts
  class UserDataUpdater
    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def process
      return false if user_data.keys.empty?

      return true if response.success?

      ErrorLog.create(
        source: account,
        data: user_data,
        message: 'Failed to update account userdata with TP',
        location: "#{self.class}#process"
      )
    end

    def response
      @response ||= account.vault_client.account_api.update_user_data(account:,
                                                                      data: user_data)
    end

    def user_data
      {
        original_type: account.original_account_type,
        current_type: account.account_type,
        type_updated_at: account.account_type_updated_at
      }
    end
  end
end
