# TODO: Once we allow users/admins to do this, we'll need to harden this code.
#  Currently, it's only used ad-hoc by engineers.
module Subscriptions
  class PlanChanger
    attr_reader :original_sub, :new_plan, :errors

    def initialize(subscription:, new_plan:, admin: nil)
      @original_sub = subscription
      @new_plan = new_plan
      @admin = admin || Admin.system_account
      @errors = []
    end

    def process
      # Cancel current subscription
      Subscriptions::Canceler.new(
        subscription: original_sub,
        code: Subscription::SCHEDULE_CHANGE_CANCEL_CODE,
        canceler: @admin
      ).process

      # Create new subscription
      creator =
        Subscriptions::Creator.new(
          household: original_sub.subscriber,
          subscription_plan: new_plan,
          billing_account: original_sub.billing_account
        )

      creator.process
      @errors = creator.errors
    end
  end
end
