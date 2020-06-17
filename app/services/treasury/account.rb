module Treasury
  class Account < Base
    RESOURCE = '/account'
    attr_accessor :account

    def initialize(account: nil)
      @account = account
    end

    def fetch_balance
      { available_balance: retrieve.available_balance }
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
        params_from_response(data.to_h).merge(
          user_ids: account_application.users.map(&:id),
          account_application: account_application
        )
      account = ::Account.create(d)
    end

    def update_from_response(response)
      account.update(params_from_response(response))
    end

    def params_from_response(response)
      d = OpenStruct.new(response)
      params = {
        tp_id: d.id,
        mask: d.account_number.to_s.split.last(4),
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
