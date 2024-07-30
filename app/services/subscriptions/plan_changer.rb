# TODO: Once we allow users/admins to do this, we'll need to harden this code.
#  Currently, it's only used ad-hoc by engineers.
module Subscriptions
  class PlanChanger
    attr_reader :original_sub, :new_plan, :errors, :new_sub

    def initialize(subscription:, new_plan:, admin: nil)
      @original_sub = subscription
      @new_plan = new_plan
      @admin = admin || Admin.system_account
      @errors = []
    end

    def process
      first_billing_date = original_sub.next_invoice.date_of_billing

      # Cancel current subscription
      Subscriptions::Canceler.new(
        subscription: original_sub,
        code: Subscription::SCHEDULE_CHANGE_CANCEL_CODE,
        canceler: @admin
      ).cancel_subscription

      # Create new subscription
      creator =
        Subscriptions::Creator.new(
          creator: original_sub.creator,
          household: original_sub.subscriber,
          subscription_plan: new_plan,
          billing_account: original_sub.billing_account,
          first_billing_date:
        )

      creator.process
      @new_sub = creator.subscription
      @errors = creator.errors
    end
  end
end
