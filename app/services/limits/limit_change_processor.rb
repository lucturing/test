module Limits
  class LimitChangeProcessor
    attr_reader :limit_restriction_change, :errors

    delegate :amount_in_cents, :limit_restriction, to: :limit_restriction_change

    def initialize(limit_restriction_change:)
      @limit_restriction_change = limit_restriction_change
      @errors = []
    end

    def process
      unless limit_restriction
        @errors << {
          field: 'limit_restriction_change',
          error: 'The LimitRestriction object cannot be found'
        }
      end
      return if @errors.present?

      if limit_restriction.update(amount_in_cents: amount_in_cents)
        limit_restriction_change.update(processed_at: Time.current)
        Limits::SyncJob.perform_later(
          limit_restriction_id: limit_restriction.id
        )
      end
    end
  end
end
