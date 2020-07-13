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
        }&to_date=#{from.strftime('%Y-%m-%d')}"
      response = client.get(resource: resource)
      transactions = []
      if response.data&.data && response.data.data != []
        (transactions << response.data).flatten
      end
      while response.data.page_next.present?
        url = response.page_next.split('treasuryprime.com')[1]
        response = client.get(resource: resource)
        if response.data && response.data != []
          (transactions << response.data).flatten
        end
      end
      transactions
    end
  end
end
