module Counterparties
  class PlaidIdReconcilerJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      cp = Counterparty.find_by(id: id)
      PlaidAdapter::PlaidIdReconciler.new(counterparty: cp).run if cp
    end
  end
end
