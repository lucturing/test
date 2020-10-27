module Treasury
  class File < Base
    RESOURCE = '/file'
    attr_accessor :response

    def retrieve(id:)
      response = client.get(resource: RESOURCE + "/#{id}")
      response.data
    end

    def create(params:)
      @response = client.post(resource: RESOURCE, data: params)
    end
  end
end
