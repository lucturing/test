class UpdateSubscriptionPlanLimits < ActiveRecord::Migration[7.0]
  def change
    SubscriptionPlan.active.each do |plan|
      plan.update!(account_limit: 5)
    end
  end
end
