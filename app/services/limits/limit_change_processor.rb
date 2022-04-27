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
        if limit_restriction.limited_object.is_a?(Card) &&
             limit_restriction.limited_object.virtual?
          Canary::Feeder.trigger(
            'cards.limit_sync_checker',
            {
              id: limit_restriction.limited_object.id,
              async: true,
              wait_until: 2.hours.from_now
            }
          )
        end
      end
    end
  end
end
