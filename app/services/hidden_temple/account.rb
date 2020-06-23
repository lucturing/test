module HiddenTemple
  class Account < Base
    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def upsert
      if online?
        client.post(resource: 'accounts', data: { external_id: account.tp_id })
      else
        true
      end
    end

    def fetch_balances
      OpenStruct.new(
        JSON.parse(client.get(resource: "/accounts/#{account.tp_id}").body)
      )
    end
  end
end
