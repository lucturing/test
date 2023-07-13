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
      subscription.update(
        subscription_plan: new_plan,
        amount_in_cents: new_plan.amount_in_cents
      )

      # TODO: Might need to delete existing invoices & recreate
      # but this works for people who haven't paid yet
      subscription
        .subscription_invoices
        .unprocessed
        .where(status: SubscriptionInvoice::PENDING_KEY)
        .each do |invoice|
          invoice.update(amount_in_cents: new_plan.amount_in_cents)
        end
    end
  end
end
