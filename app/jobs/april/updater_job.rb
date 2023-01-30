module April
  class UpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        tax_filing = TaxFiling.find_by(id: id)
        April::Updater.new(tax_filing: tax_filing).process if tax_filing
      end
    end
  end
end
