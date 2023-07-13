team = Team.find 'XYZ'
# subscription = Subscription.find 36
subscription = team.subscription
new_plan = SubscriptionPlan.find_by(code: 'automation_plus_monthly_joint')
Subscriptions::PlanChanger.new(
  subscription: subscription, 
  new_plan: new_plan
).process
