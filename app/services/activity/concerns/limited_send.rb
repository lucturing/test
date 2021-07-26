module Activity
  module Concerns
    module LimitedSend
      extend ActiveSupport::Concern

      included do
        def limit_send
          return if alerted_thrice_or_more? || alerted_this_week?
          yield
          counter.increment!
        end

        private

        def has_undismissed_alert?
          user_alerts.active.present?
        end

        def alerted_this_week?
          last_alerted_at = user_alerts.maximum(:created_at)
          return false if last_alerted_at.blank?

          last_alerted_at > 1.week.ago
        end

        def alerted_thrice_or_more?
          counter.count >= 3
        end

        def user_alerts
          @user_alerts ||= Alert.where(event: self.class::EVENT, user: user)
        end

        def counter
          @counter ||= Caching::Counter.new(user, scope: self.class::EVENT)
        end
      end
    end
  end
end
