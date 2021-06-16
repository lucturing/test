module Canaryable
  extend ActiveSupport::Concern

  included do
    belongs_to :canary_reviewer, polymorphic: true, optional: true
    scope :for_canary_review, -> { where(canary_reviewer_id: nil) }

    def canary_reviewed?
      canary_reviewer_id.present?
    end
  end
end
