module Accounts
  class Balance
    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def client
      Treasury::Account.new(account: account)
    end

    def fetch
      if ENV['SKIP_BALANCE_CHECKING'] == 'true'
        {
          available_balance: 0, current_balance: 0, last_balance_updates_at: nil
        }
      else
        balance_data =
          if ENV['HT_ENABLED'] == 'true'
            begin
              HiddenTemple::Account.new(account: account).fetch_balances
            rescue StandardError
              {
                available_balance: 0,
                current_balance: 0,
                last_balance_updates_at: nil
              }
            end
          else
            client.retrieve
          end
        bal = balance_data.available_balance || 0
        cur_bal = balance_data.current_balance || 0
        account.update(
          last_available_balance: bal,
          last_current_balance: cur_bal,
          last_balance_updates_at: Time.now.utc
        )
        if bal < 0
          account.users.map do |user|
            ActivityEvent.create(
              user: user,
              event: Activity::Accounts::NegativeBalanceTriggered::EVENT,
              meta: {
                id: account.id, available_balance: bal, current_balance: cur_bal
              }
            )
          end
        end
        OpenStruct.new(
          available_balance: bal,
          current_balance: cur_bal,
          last_balance_updates_at: account.last_balance_updates_at
        )
      end
    end
  end
end
