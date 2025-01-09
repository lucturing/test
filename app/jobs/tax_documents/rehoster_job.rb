module TaxDocuments
  class RehosterJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      tax_document = TaxDocument.find(id)

      TaxDocuments::Rehoster.new(
        tax_document:
      ).process
    end
  end
end
