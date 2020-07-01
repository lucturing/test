module Treasury
  class Ach < Base
    RESOURCE = '/ach'

    def create(params)
      response = client.post(resource: RESOURCE, data: params)
    end
  end
end
