module Subscriptions
  class Canceler
    attr_reader :subscription, :code, :canceler

    def initialize(subscription:, canceler:, code: nil)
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
              SubscriptionInvoice::COMPLETED_KEY && subscription.next_invoice
          subscription.next_invoice.date_of_billing
        else
          Date.today
        end
    end

    def process(
      revoke_features_immediately: false,
      skip_feature_disablement: false
    )
      subscription.refunder&.process
      cancel_subscription

      return if skip_feature_disablement

      subscription.update(
        deactivate_features_on:
          if revoke_features_immediately
            Date.today
          else
            features_should_disable_on
          end
      )

      return unless subscription.deactivate_features_on == Date.today

      Subscriptions::ZetaPlusFeatureManager.new(subscription:)
                                           .disable
    end

    def cancel_subscription
      subscription.update(
        cancelation_code: code || Subscription::GENERAL_CANCEL_CODE,
        canceled_at: Time.current,
        canceler:,
        status: Subscription::CANCELED_KEY
      )
      subscription.subscription_invoices.unprocessed.update_all(
        billing_cancelation_reason: code || Subscription::GENERAL_CANCEL_CODE,
        billing_canceled_at: Time.current,
        status: SubscriptionInvoice::CANCELED_KEY,
        updated_at: Time.current
      )
      subscription
        .subscription_invoices
        .where(status: SubscriptionInvoice::BILLING_ERROR_KEY).map { |si| si.update(status: SubscriptionInvoice::DEAD_KEY) }
    end
  end
end
