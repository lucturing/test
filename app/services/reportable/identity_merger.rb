module Reportable
  class IdentityMerger
    attr_accessor :user, :to_merge

    def initialize(user:, identity_to_merge:)
      @user = user
      @to_merge = identity_to_merge
    end

    def process
      if user.reportable_identity.nil?
        to_merge.update!(source: user)
      else
        id = user.reportable_identity.id
        to_merge.analytics_events.update_all(reportable_identity_id: id)
        to_merge.reportable_events.update_all(reportable_identity_id: id)
        # to_merge.utm_records.update_all(reportable_identity_id: id)
        # to_merge.mail_subscribers.update_all(reportable_identity_id: id)
        to_merge.destroy
      end
    end
  end
end
