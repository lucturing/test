module Counterparties
  class IdentityUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      IdentityUpdater.new(counterparty: Counterparty.find(id)).process
    end
  end
end
