# == Schema Information
#
# Table name: subscription_plans
#
#  id                              :bigint           not null, primary key
#  account_limit                   :integer          default(1), not null
#  active                          :boolean          default(TRUE), not null
#  amount_in_cents                 :integer          not null
#  code                            :string           not null
#  eligible_team_types             :text             default([]), not null, is an Array
#  free_trial_quantity             :integer          default(0), not null
#  free_trial_type                 :string           default("months"), not null
#  frequency                       :string           not null
#  member_limit                    :integer          default(1), not null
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
class SubscriptionPlan < ApplicationRecord
  TIER_TWO_MONTHLY_KEY = 'tier_2_monthly'
  TIER_TWO_YEARLY_KEY = 'tier_2_yearly'
  TIER_TWO_MONTHLY_RESUB_KEY = 'tier_2_monthly_resub'
  TIER_TWO_YEARLY_RESUB_KEY = 'tier_2_yearly_resub'
  TIER_TWO_MONTHLY_INSTANT_KEY = 'tier_2_monthly_instant'
  TIER_TWO_YEARLY_INSTANT_KEY = 'tier_2_yearly_instant'

  INITIAL_SUBSCRIPTION_CODES = [
    TIER_TWO_MONTHLY_KEY,
    TIER_TWO_YEARLY_KEY
  ].freeze

  RESUBSCRIPTION_CODES = [
    TIER_TWO_MONTHLY_RESUB_KEY,
    TIER_TWO_YEARLY_RESUB_KEY
  ].freeze

  scope :active, -> { where(active: true) }
  scope :resubscription, -> { where(code: RESUBSCRIPTION_CODES) }

  def self.default_plan
    find_by(code: TIER_TWO_MONTHLY_KEY)
  end

  def calc_billing_start_date(base = Date.today)
    if free_trial_type == 'months'
      base + free_trial_quantity.months
    elsif free_trial_type == 'days'
      base + free_trial_quantity.days
    else
      base
    end
  end

  def humanized_trial_period
    "#{free_trial_quantity}-#{free_trial_type.singularize}"
  end

  def yearly?
    frequency == 'yearly'
  end

  def monthly?
    frequency == 'monthly'
  end

  def feature_set
    [TeamFeature::PAYCHECK_AUTOMATION, TeamFeature::CARDS_PLUS]
  end

  def bill_immediately?
    free_trial_quantity == 0
  end
end
