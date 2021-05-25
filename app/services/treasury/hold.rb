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
      if HiddenTemple::Client.online?
        HiddenTemple::ActiveHolds.new(id: account.tp_id).retrieve
      else
        client.get(resource: "#{resource}")
      end
    end
  end
end
