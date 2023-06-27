module Subscriptions
  class Canceler
    attr_reader :subscription, :code, :canceler

    def initialize(subscription:, code: nil, canceler:)
      @subscription = subscription
      @code = code
      @canceler = canceler
    end

    def process
      subscription.subscription_invoices.unprocessed.update_all(
        billing_cancelation_reason: code || Subscription::GENERAL_CANCEL_CODE,
        billing_canceled_at: Time.current,
        status: Subscription::CANCELED_KEY
      )
      subscription.update(
        cancelation_code: code || Subscription::GENERAL_CANCEL_CODE,
        canceled_at: Time.current,
        canceler: canceler,
        status: Subscription::CANCELED_KEY
      )
    end
  end
end
