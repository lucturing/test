module Treasury
  class Statement < Base
    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def resource
      "/account/#{account.tp_id}/statement"
    end

    def retrieve(date:)
      d = date.strftime('%Y-%m')
      client.get(resource: "#{resource}?date=#{d}")
    end
  end
end
