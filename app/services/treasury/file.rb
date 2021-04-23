module Treasury
  class File < Base
    RESOURCE = '/file'
    attr_accessor :response

    def retrieve(id:)
      response = client.get(resource: RESOURCE + "/#{id}")
      response.data
    end

    def create(file:, content_type: 'image/jpeg')
      @response ||=
        Response.new(
          client.write_connection.post do |req|
            req.url client.format_url(RESOURCE)
            req.headers['Content-Type'] = content_type
            req.body = ::File.read(file.tempfile)
          end
        )
    end
  end
end
