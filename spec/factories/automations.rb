# == Schema Information
#
# Table name: automations
#
#  id                          :bigint           not null, primary key
#  activated_at                :datetime
#  amount_in_cents             :integer
#  cached_schedule             :jsonb
#  day_one                     :integer          not null
#  day_two                     :integer
#  deleted_at                  :datetime
#  deleted_by_feature_disabler :boolean          default(FALSE), not null
#  deleter_type                :string
#  disbursement_strategy       :string           default("user_defined"), not null
#  fallback_to_ats             :boolean          default(FALSE), not null
#  frequency                   :string           not null
#  name                        :string
#  source_type                 :string
#  starts_on                   :date
#  type                        :string           default("Paycheck"), not null
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  account_id                  :bigint           not null
#  creator_id                  :bigint           not null
#  deleter_id                  :integer
#  owner_id                    :bigint
#  recurring_item_stream_id    :integer
#  replaced_automation_id      :integer
#  source_id                   :bigint
#
# Indexes
#
#  index_automations_on_account_id                 (account_id)
#  index_automations_on_cached_schedule            (cached_schedule) USING gin
#  index_automations_on_creator_id                 (creator_id)
#  index_automations_on_deleted_at                 (deleted_at)
#  index_automations_on_owner_id                   (owner_id)
#  index_automations_on_recurring_item_stream_id   (recurring_item_stream_id)
#  index_automations_on_replaced_automation_id     (replaced_automation_id)
#  index_automations_on_source_type_and_source_id  (source_type,source_id)
#  index_automations_on_type                       (type)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (creator_id => users.id)
#  fk_rails_...  (owner_id => users.id)
#
FactoryBot.define do
  factory :automation do
    transient do
      disbursements { [] }
      skip_payday_generation { false }
    end
    activated_at { Time.current }
    amount_in_cents { 1_000_000 }
    day_one { 1 }
    day_two { 15 }
    frequency { 'semi_monthly' }
    name { 'My Paycheck' }
    type { 'Paycheck' }
    starts_on { Date.today }
    account { create(:account) }
    creator { account.users.first }

    after(:build) { |a, _e| a.creator = a.creator || a.account.users.first }

    trait :active do
      activated_at { Time.current }
    end

    trait :with_rules do
      after(:create) do |a, e|
        create(
          :automation_rule,
          (e.skip_payday_generation ? :skip_payday_generation : nil),
          automation: a
        ).tap do |pr|
          pr.automation_disbursements.create!(e.disbursements)
        end
        begin
          a.reload
        rescue ActiveRecord::RecordNotFound
          Automation.find(a.id)
        end
      end
    end

    trait :with_stream do
      type { 'Paycheck' }
      recurring_item_stream { create(:recurring_item_stream) }
    end

    trait :with_tran do
      type { 'RecurringDeposit' }
      name { 'Some random TX' }
      source do
        create(
          :tran,
          account:,
          amount_in_cents:,
          name:
        )
      end
    end

    trait :with_recurring_transfer do
      type { 'RecurringDeposit' }
      source { create(:recurring_transfer, account:, creator:) }
    end

    trait :with_automation_disbursement do
      type { 'RecurringDeposit' }
      source do
        create(:automation_disbursement, account:, creator:)
      end
    end

    trait :with_paycheck_stream do
      type { 'Paycheck' }
      source { create(:paycheck_stream, account:) }
    end
  end
end
