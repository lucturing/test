module Treasury
  class CheckDeposit < Base
    RESOURCE = '/counterparty'
    attr_accessor :response

    def retrieve(id:)
      response = client.get(resource: RESOURCE + "/#{id}")
      response.data
    end

    def create(params:)
      @response = client.post(resource: RESOURCE, data: params)
      response&.data
    end
  end
end
