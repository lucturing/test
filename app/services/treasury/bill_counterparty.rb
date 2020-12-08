module Treasury
  class BillCounterparty < Base
    RESOURCE = '/billpay/counterparty'

    def retrieve(id:)
      response = client.get(resource: RESOURCE + "/#{id}")
      response.data
    end

    def create(params:)
      client.post(resource: RESOURCE, data: params)
    end
  end
end
