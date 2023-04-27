module PlaidApi
  class InstitutionSyncJob < ActiveJob::Base
    queue_as :low

    def perform
      InstitutionSync.new.process
    end
  end
end
