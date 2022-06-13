module Counterparties
  class IdentityMatcherJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      IdentityMatcher.new(counterparty: Counterparty.find(id)).process
    end
  end
end
