module InternalAccounts
  class UpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        InternalAccount.find_by(id: id)&.update_from_source
      else
        InternalAccount
          .all
          .pluck(:id)
          .map { |id| UpdaterJob.perform_later(id: id) }
      end
    end
  end
end
