module HiddenTemple
  class Book < Base
    attr_reader :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def retrieve
      resp = client.get(resource: "/books/#{transfer.tp_id}").body
      JSON.parse(resp)['book']
    end

    def params
      Transfers::Handlers::ExternalBook.new(transfer: transfer).create_params
    end

    def create
      if online?
        client.post(
          resource: 'books',
          data: params.merge(external_id: transfer.tp_id, process_now: true)
        )
      else
        true
      end
    end
  end
end
