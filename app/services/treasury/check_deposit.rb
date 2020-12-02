module Treasury
  class CheckDeposit < Base
    RESOURCE = '/check_deposit'
    attr_accessor :response

    def retrieve(id:)
      client.get(resource: RESOURCE + "/#{id}")
    end

    def create(params:)
      client.post(resource: RESOURCE, data: params)
    end
  end
end
