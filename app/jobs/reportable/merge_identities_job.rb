module Reportable
  class MergeIdentitiesJob < ActiveJob::Base
    queue_as :low

    def perform(user_id:, to_merge_id:)
      user = User.find_by(id: user_id)
      to_merge = Reportable::Identity.find_by(id: to_merge_id)

      if user && to_merge
        Reportable::IdentityMerger.new(
          user: user,
          identity_to_merge: to_merge
        ).process
      end
    end
  end
end
