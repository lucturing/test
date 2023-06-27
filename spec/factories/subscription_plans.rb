# == Schema Information
#
# Table name: subscription_plans
#
#  id                              :bigint           not null, primary key
#  active                          :boolean          default(TRUE), not null
#  amount_in_cents                 :integer          not null
#  code                            :string           not null
#  eligible_team_types             :text             default([]), not null, is an Array
#  free_trial_quantity             :integer          default(0), not null
#  free_trial_type                 :string           default("months"), not null
#  frequency                       :string           not null
#  name                            :string           not null
#  refund_proration_on_cancelation :boolean          default(FALSE), not null
#  team_limit                      :integer          default(1), not null
#  ui_exposed                      :boolean          default(FALSE), not null
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#
# Indexes
#
#  index_subscription_plans_on_active               (active)
#  index_subscription_plans_on_code                 (code)
#  index_subscription_plans_on_eligible_team_types  (eligible_team_types) USING gin
#  index_subscription_plans_on_ui_exposed           (ui_exposed)
#
FactoryBot.define do
  factory :subscription_plan do
    name { "MyString" }
    code { "MyString" }
    amount_in_cents { 1 }
    frequency { "MyString" }
    active { false }
    team_limit { 1 }
    free_trial_quantity { 1 }
    free_trial_type { "MyString" }
    ui_exposed { false }
    refund_proration_on_cancelation { false }
    eligible_team_types { "MyString" }
  end
end
