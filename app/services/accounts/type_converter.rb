module Accounts
  class TypeConverter
    attr_reader :account, :new_account_type

    def initialize(account:, new_account_type:)
      @account = account
      @new_account_type = new_account_type
    end

    def process
      return false if account.account_type == new_account_type
      return false unless new_account_type.in?(Account::ACCOUNT_TYPES)

      Accounts::UserDataUpdaterJob.perform_later(id: account.id)

      SystemLog.create(
        creator: Admin.system_account,
        context: 'account_action',
        event: 'account_type_change',
        source: account,
        message: "Account type changed to #{new_account_type}",
        data: {
          original_account_type: account.account_type,
          new_account_type:
        }
      )

      account.update(
        zeta_pay_eligible: false,
        account_type: new_account_type,
        account_type_updated_at: Time.current
      )
    end
  end
end
