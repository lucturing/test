# == Schema Information
#
# Table name: paychecks
#
#  id                       :bigint           not null, primary key
#  activated_at             :datetime
#  amount_in_cents          :integer
#  day_one                  :integer          not null
#  day_two                  :integer
#  deleted_at               :datetime
#  deleter_type             :string
#  frequency                :string           not null
#  name                     :string
#  starts_on                :date
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :bigint           not null
#  creator_id               :bigint           not null
#  deleter_id               :integer
#  owner_id                 :bigint
#  recurring_item_stream_id :integer
#
# Indexes
#
#  index_paychecks_on_account_id                (account_id)
#  index_paychecks_on_creator_id                (creator_id)
#  index_paychecks_on_deleted_at                (deleted_at)
#  index_paychecks_on_owner_id                  (owner_id)
#  index_paychecks_on_recurring_item_stream_id  (recurring_item_stream_id)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (creator_id => users.id)
#  fk_rails_...  (owner_id => users.id)
#
FactoryBot.define do
  factory :paycheck do
    transient { disbursements { [] } }
    activated_at { Time.current }
    amount_in_cents { 10000_00 }
    day_one { 1 }
    day_two { 15 }
    frequency { 'semi_monthly' }
    name { 'My Paycheck' }
    starts_on { Date.today }
    account { create(:account) }

    after(:build) do |paycheck, e|
      paycheck.creator = paycheck.creator || paycheck.account.users.first
    end
    trait :with_rules do
      after(:create) do |paycheck, e|
        create(:paycheck_rule, paycheck: paycheck).tap do |pr|
          pr.automation_disbursements.create(e.disbursements)
        end
      end
    end

    trait :with_stream do
      recurring_item_stream { create(:recurring_item_stream) }
    end
  end
end
