module ExternalAccounts
  class BalanceSnapshotJob < ActiveJob::Base
    queue_as :low

    def perform(external_account_id: nil)
      if external_account_id
        ea = ExternalAccount.find_by(id: external_account_id)
        if ea
          ExternalAccounts::BalanceSnapshotter.new(external_account: ea).capture
        end
      else
        ExternalAccount.not_deleted.where(linked: true).pluck(:id).map do |id|
          BalanceSnapshotJob.perform_later(external_account_id: id)
        end
      end
    end
  end
end
