module Activity
  module Transfers
    class FundingAchProcessed < Activity::Base
      include ApplicationHelper

      EVENT = 'funding_ach_processed'
      THRESHOLD = 500_00

      delegate :ach?, :from, to: :transfer
      delegate :last_available_balance, to: :from

      def transfer
        @transfer ||= Transfer.find_by(id: meta['id'])
      end

      def process
        unless transfer && ach? && last_available_balance >= THRESHOLD
          return false
        end

        Analytics::Clients::Branch.track_custom(
          global_id: user.global_id,
          event: 'LinkedBalanceQualityHigh',
          ip: user.analytics_events.where.not(ip_address: nil).last&.ip_address
        )
        Analytics::Clients::Facebook.new.log_event(
          event_name: 'LinkedBalanceQualityHigh',
          user: user
        )
        Analytics::Clients::Ga.new.log_event(
          event_name: 'LinkedBalanceQualityHigh',
          user: user
        )
        AsyncClientEvent.create(
          user: user,
          name: 'LinkedBalanceQualityHigh',
          target: 'firebase'
        )
      end

      def process_async
        Activity::AsyncProcessJob.perform_later(activity_event_id: id)
      end
    end
  end
end
