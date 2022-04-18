module Analytics
  module Handlers
    class PartnerOffers
      attr_reader :analytics_event, :result

      def initialize(analytics_event:)
        @analytics_event = analytics_event
      end

      def name_matches?
        analytics_event.name.include?('partner-offer')
      end

      def process
        return unless name_matches?

        @result =
          PartnerOfferAnalytic.create(
            user_id: analytics_event.user_id,
            partner_offer_id: analytics_event.data['id'],
            duuid: analytics_event.duuid,
            ip_address: analytics_event.ip_address,
            name: analytics_event.name,
            source: analytics_event.source,
            target: analytics_event.target,
            data: analytics_event.data
          )
      end
    end
  end
end
