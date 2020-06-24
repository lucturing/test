module Treasury
  class Account < Base
    RESOURCE = '/account'
    attr_accessor :account

    def initialize(account: nil)
      @account = account
    end

    def fetch_balance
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
            retrieve
          end
        bal = balance_data.available_balance || 0
        cur_bal = balance_data.current_balance || 0
        account.update(
          last_available_balance: bal,
          last_current_balance: cur_bal,
          last_balance_updates_at: Time.now.utc
        )
        {
          available_balance: bal,
          current_balance: cur_bal,
          last_balance_updates_at: account.last_balance_updates_at
        }
      end
    end

    def retrieve
      response = client.get(resource: "#{RESOURCE}/#{account.tp_id}")
      if response.success?
        response.data
      else
        raise Exception.new
      end
    end

    def create_from_id(id:, account_application:)
      data = Account.new(account: OpenStruct.new(tp_id: id)).retrieve
      d =
        params_from_data(data.to_h).merge(
          account_application_id: account_application.id
        )
      account = ::Account.create(d)
      account_application.users.map do |user|
        account.account_ownerships.create(user: user)
      end
      account_application.update(status: 'approved')
      HiddenTemple::Account.new(account: account).upsert
      account
    end

    def params_from_data(data)
      d = OpenStruct.new(data)
      params = {
        tp_id: d.id,
        mask: d.account_number.to_s.split('').last(4).join(''),
        last_available_balance: d.available_balance || 0,
        name: d.name,
        tp_funded: d.funded,
        tp_locked: d.locked,
        tp_type: d.account_type,
        status: d.status
      }
      if d.funded && !account.initially_funded_at
        params.initially_funded_at = Time.now.utc
      end
      params
    end
  end
end
