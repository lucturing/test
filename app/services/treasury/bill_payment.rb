module Treasury
  class BillPayment < Base
    RESOURCE = '/billpay/payment'

    def retrieve(id:)
      client.get(resource: RESOURCE + "/#{id}")
    end

    def create(params:)
      client.post(resource: RESOURCE, data: params)
    end

    def update(id:, params:)
      client.patch(resource: RESOURCE + "/#{id}", data: params)
    end
  end
end
