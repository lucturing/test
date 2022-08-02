module Tasks
  class DdTierDisableJob < ActiveJob::Base
    queue_as :low

    def perform(account_id: nil)
      if account_id
        account = Account.find(account_id)
        Tiers::Qualifier
          .new(tier: Tiers::Qualifier::DD_TIER, obj: account)
          .disabler
          .process
      else
        Account
          .need_dd_tier_disabled
          .pluck(:id)
          .map { |id| DdTierDisableJob.perform_later(account_id: id) }
      end
    end
  end
end
