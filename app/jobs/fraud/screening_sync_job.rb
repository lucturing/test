module Fraud
  class ScreeningSyncJob < ActiveJob::Base
    queue_as :low

    def perform
      Fraud::SanctionsUpserter.new.process
    end
  end
end
