module Treasury
  class Person < Base
    RESOURCE = '/person'

    attr_reader :response

    def retrieve(id:)
      @response = client.get(resource: RESOURCE + "/#{id}")
      if response.success?
        response.data
      else
        raise ::Treasury::Errors::PersonError.new(
                "Cannot retrieve a Person #{id}"
              )
      end
    end
  end
end
