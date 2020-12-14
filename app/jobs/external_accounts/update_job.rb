module ExternalAccounts
  class UpdateJob < ActiveJob::Base
    queue_as :low

    def perform(external_account_id: nil)
      if external_account_id
        account = ExternalAccount.find_by(id: external_account_id)
        account.update_from_source
      else
        LiabilityUpdater.enqueue_for_update
      end
    end
  end
end
