module April
  class UpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      return true
      if id
        tax_filing = TaxFiling.find_by(id: id)
        April::Updater.new(tax_filing: tax_filing).process if tax_filing
      else
        TaxFiling
          .where('next_update_at <= ?', Time.current)
          .find_each { |tf| tf.enqueue_updates(no_wait: true) }
      end
    end
  end
end
