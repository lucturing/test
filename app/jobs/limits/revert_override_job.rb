module Limits
  class RevertOverrideJob < ActiveJob::Base
    queue_as :urgent

    def perform(limit_restriction_id: nil)
      if limit_restriction_id
        lr = LimitRestriction.find(limit_restriction_id)
        Limits::Upserter.new(
          limited_object: lr.limited_object,
          context: LimitRestriction::RISK_UPDATED_CONTEXT
        ).process
      else
        LimitRestriction
          .due_for_reverting
          .pluck(:id)
          .map { |i| RevertOverrideJob.perform_later(limit_restriction_id: i) }
      end
    end
  end
end
