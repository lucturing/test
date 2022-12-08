module Analytics
  module Clients
    class Mixpanel
      attr_reader :profile, :user
      def initialize(profile: nil)
        @profile = profile
        @user = profile.user
      end

      def online?
        ENV['MIXPANEL_TOKEN'].present?
      end

      def profile_params
        params = {
          '$first_name' => user.first_name,
          '$last_name' => user.last_name,
          '$email' => user.email,
          '$user_id' => user.id,
          '$created_at' => user.created_at.iso8601,
          '$user_cohort' => user.cohort&.name,
          '$first_product' => user.first_product,
          '$team_count' => user.relationships.active.count,
          '$card_activated' =>
            user.accounts.first&.has_card_transactions? ? 1 : 0,
          '$pmf_response' => pmf_response
        }
      end

      def ip_address
        user.analytics_events.where.not(ip_address: nil).last&.ip_address
      end

      def sync
        return false unless online?

        client.people.set(
          profile.external_id,
          profile_params,
          ip_address || 0,
          {
            # ip address goes here
            '$ignore_time' => 'true'
          }
        )
      end

      def pmf_response
        response =
          user
            .survey_responses
            .pmf_1
            .where(dismissed: false)
            .where.not(results: nil)
            .order(created_at: :desc)
            .last
        return '' unless response && response.results.present?
        response.results.select { |r| r['order'] == '1' }.first['answer']
      end

      def record_event(event:)
        return false if event.target != 'mixpanel'
        client.track(
          profile.external_id,
          event.name,
          event.data,
          event.ip_address || 0
        )
      end

      def client
        @client ||= ::Mixpanel::Tracker.new(ENV['MIXPANEL_TOKEN'])
      end
    end
  end
end
