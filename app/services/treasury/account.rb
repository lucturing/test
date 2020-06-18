module Treasury
  class Account < Base
    RESOURCE = '/account'
    attr_accessor :account

    def initialize(account: nil)
      @account = account
    end

    def fetch_balance
      if ENV['SKIP_BALANCE_CHECKING'] == 'true'
        { available_balance: 0 }
      else
        bal = retrieve.available_balance || 0
        account.update(last_available_balance: 0)
        { available_balance: bal }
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
