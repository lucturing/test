module Subscriptions
  class ZetaPlusFeatureManager
    attr_reader :subscription

    def initialize(subscription:)
      @subscription = subscription
    end

    def teams
      subscription.subscriber.teams.active
    end

    def enable
      run(:enable)
    end

    def disable
      run(:disable)
    end

    def run(method)
      teams.map do |team|
        subscription
          .subscription_plan
          .feature_set
          .map do |feature|
            Features::Flipper
              .new(owner: team, feature: TeamFeature.find_by(name: feature))
              .send(method)
          end
      end
    end
  end
end
