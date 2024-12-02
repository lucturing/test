module CachedSchedulable
  extend ActiveSupport::Concern

  included do
    unless respond_to?(:should_refresh_cached_schedule?)
      def should_refresh_cached_schedule?
        Rails.logger.error(
          "#{self.class.name} does not implement should_refresh_cached_schedule?"
        )
        false
      end
    end

    def schedule
      cached_schedule.presence || historical_and_upcoming_schedule
    end

    def refresh_cached_schedule
      return unless should_refresh_cached_schedule?

      update(cached_schedule: historical_and_upcoming_schedule)
    end
  end
end
