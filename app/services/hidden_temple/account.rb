module HiddenTemple
  class Account < Base
    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def external_id
      account.respond_to?(:tp_id) ? account.tp_id : account.external_id
    end

    def upsert
      return true unless online?
      client.post(
        resource: 'accounts',
        data: {
          external_id: external_id,
          emails: account.users.map(&:email).to_json
        }
      )
      account.update(last_transaction_posted_at: 1.year.ago)
    end

    def fetch_balances
      OpenStruct.new(
        JSON.parse(client.get(resource: "/accounts/#{external_id}").body)
      )
    end
  end
end
