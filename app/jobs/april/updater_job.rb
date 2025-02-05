module April
  class UpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      tax_filing = TaxFiling.find_by(id:)
      raise SafeJobRetryError unless tax_filing

      April::Updater.new(tax_filing:).process
    end
  end
end
