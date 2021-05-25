module Treasury
  class Hold < Base
    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def resource
      "/account/#{account.tp_id}/active_holds"
    end

    def retrieve
      client.get(resource: "#{resource}")
    end
  end
end
