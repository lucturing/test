# TODO: Once we allow users/admins to do this, we'll need to harden this code.
#  Currently, it's only used ad-hoc by engineers.
module Subscriptions
  class PlanChanger
    attr_reader :subscription, :new_plan

    def initialize(subscription:, new_plan:)
      @subscription = subscription
      @new_plan = new_plan
    end

    def process
      old_plan = subscription.subscription_plan
      subscription.update(
        subscription_plan: new_plan,
        amount_in_cents: new_plan.amount_in_cents
      )

      if old_plan.frequency != new_plan.frequency
        subscription.subscription_invoices.unprocessed.update_all(
          billing_cancelation_reason: Subscription::SCHEDULE_CHANGE_CANCEL_CODE,
          billing_canceled_at: Time.current,
          status: Subscription::CANCELED_KEY
        )
      else
        subscription
          .subscription_invoices
          .unprocessed
          .where(status: SubscriptionInvoice::PENDING_KEY)
          .each do |invoice|
            invoice.update(amount_in_cents: new_plan.amount_in_cents)
          end
      end

      subscription.create_subscription_invoices
    end
  end
end
