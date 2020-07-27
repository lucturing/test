module Treasury
  class Transaction < Base
    attr_reader :id

    def initialize(id:)
      @id = id
    end

    def resource
      "/account/#{id}/transaction"
    end

    def retrieve(from:, to: Time.now.utc)
      page_size = 100
      url =
        "#{resource}?page_size=#{page_size}&from_date=#{
          from.strftime('%Y-%m-%d')
        }&to_date=#{to.strftime('%Y-%m-%d')}"
      response = client.get(resource: url)
      transactions = []
      if response.data&.data && response.data.data != []
        (transactions << response.data.data).flatten!
      end
      while response.data.page_next.present?
        url = response.data.page_next.split('treasuryprime.com')[1]
        response = client.get(resource: url)
        if response.data&.data && response.data.data != []
          (transactions << response.data.data).flatten!
        end
      end
      transactions
    end
  end
end
