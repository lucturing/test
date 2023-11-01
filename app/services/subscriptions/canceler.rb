module Subscriptions
  class Canceler
    attr_reader :subscription, :code, :canceler

    def initialize(subscription:, code: nil, canceler:)
      @subscription = subscription
      @code = code
      @canceler = canceler
    end

    def features_should_disable_on
      @features_should_disable_on ||=
        if subscription.free_trial_ends_on == Date.today
          Date.today
        elsif subscription.free_trial_ends_on > Date.today
          subscription.free_trial_ends_on
        elsif subscription.last_billed_invoice&.status ==
              SubscriptionInvoice::COMPLETED_KEY
          subscription.next_invoice.date_of_billing
        else
          Date.today
        end
    end

    def process(revoke_features_immediately: false)
      subscription.update(
        cancelation_code: code || Subscription::GENERAL_CANCEL_CODE,
        canceled_at: Time.current,
        canceler: canceler,
        status: Subscription::CANCELED_KEY,
        deactivate_features_on:
          revoke_features_immediately ? Date.today : features_should_disable_on
      )
      subscription.subscription_invoices.unprocessed.update_all(
        billing_cancelation_reason: code || Subscription::GENERAL_CANCEL_CODE,
        billing_canceled_at: Time.current,
        status: Subscription::CANCELED_KEY
      )

      subscription.refunder&.process

      if subscription.deactivate_features_on == Date.today
        Subscriptions::ZetaPlusFeatureManager.new(subscription: subscription)
          .disable
      end
    end
  end
end
