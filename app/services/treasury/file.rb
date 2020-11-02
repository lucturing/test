module Treasury
  class File < Base
    RESOURCE = '/file'
    attr_accessor :response

    def retrieve(id:)
      response = client.get(resource: RESOURCE + "/#{id}")
      response.data
    end

    def create(params:, content_type: 'image/jpeg')
      @response =
        client.post(
          resource: RESOURCE, data: params, content_type: content_type
        )
    end
  end
end
