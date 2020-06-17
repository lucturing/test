module Treasury
  class Account < Base
    RESOURCE = '/account'
    attr_accessor :account

    def initialize(account: nil)
      @account = account
    end

    # @todo - bring this online when we've got sandbox access`
    def fetch_balance
      # d = OpenStruct.new(retrieve)
      # { available_balance: d.available_balance }
      { available_balance: 10_000 }
    end

    def retrieve
      client.get(resource: "#{RESOURCE}/#{account.tp_id}")
    end

    def create_from_id(id:, account_application:)
      response = Account.new(account: OpenStruct.new(tp_id: id)).retrieve
      account_data =
        response.data.to_h.merge(user_ids: account_application.users.map(&:id))
      account = ::Account.create(account_data)
    end

    def update_from_response(response)
      account.update(params_from_response(response))
    end

    def params_from_response(response)
      d = OpenStruct.new(response)
      params = {
        mask: d.account_number.to_s.split.last(4),
        last_available_balance: d.available_balance,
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
