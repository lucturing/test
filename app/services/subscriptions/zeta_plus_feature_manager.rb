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

    def run(method, team = nil)
      (team ? [team] : teams).map do |t|
        subscription
          .subscription_plan
          .feature_set
          .map do |feature|
            Features::Flipper
              .new(owner: t, feature: TeamFeature.find_by(name: feature))
              .send(method)
          end
      end
    end
  end
end
