# == Schema Information
#
# Table name: subscriptions
#
#  id                          :bigint           not null, primary key
#  amount_in_cents             :integer
#  cancelation_code            :string
#  canceled_at                 :datetime
#  canceler_type               :string
#  deactivate_features_on      :date
#  deactivated_features_at     :datetime
#  first_billing_date          :date
#  force_billed_at             :datetime
#  free_trial_ends_on          :date
#  original_first_billing_date :date
#  original_free_trial_ends_on :date
#  status                      :string
#  subscriber_type             :string
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  billing_account_id          :integer
#  canceler_id                 :integer
#  creator_id                  :integer
#  force_billed_by_user_id     :integer
#  subscriber_id               :integer
#  subscription_plan_id        :integer          not null
#
# Indexes
#
#  index_subscriptions_on_billing_account_id                 (billing_account_id)
#  index_subscriptions_on_status                             (status)
#  index_subscriptions_on_subscriber_type_and_subscriber_id  (subscriber_type,subscriber_id)
#
FactoryBot.define do
  factory :subscription do
    billing_account { create(:account) }
    subscription_plan { create(:subscription_plan) }
    amount_in_cents { 1 }
    free_trial_ends_on { 1.month.from_now }
    first_billing_date { 1.month.from_now }

    trait :active do
      status { 'active' }
    end

    trait :paid do
      free_trial_ends_on { 1.day.ago }
      first_billing_date { 1.day.ago }
      after(:create) do |s|
        [
          create(
            :subscription_invoice,
            :paid,
            account: s.billing_account,
            subscription: s
          )
        ]
      end
    end

    after(:build) do |s|
      s.subscriber = s.billing_account.team&.household unless s.subscriber
    end
  end
end
