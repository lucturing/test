module TaxDocuments
  class FilerJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      tax_document = TaxDocument.find(id)

      TaxDocuments::Filer.new(
        tax_document:
      ).process
    end
  end
end
