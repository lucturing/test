module Canaryable
  extend ActiveSupport::Concern

  included do
    belongs_to :canary_reviewer, polymorphic: true, optional: true

    def canary_reviewed?
      canary_reviewer_id.present?
    end
  end
end
