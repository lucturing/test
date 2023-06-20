# == Schema Information
#
# Table name: paycheck_rules
#
#  id                       :bigint           not null, primary key
#  deleted_at               :datetime
#  deleter_type             :string
#  deprecated_disbursements :jsonb
#  paycheck_cycle           :string           not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  deleter_id               :integer
#  paycheck_id              :bigint           not null
#
# Indexes
#
#  index_paycheck_rules_on_paycheck_id  (paycheck_id)
#
# Foreign Keys
#
#  fk_rails_...  (paycheck_id => paychecks.id)
#
FactoryBot.define do
  factory :paycheck_rule do
    transient { disbursements { [] } }

    paycheck_cycle { PaycheckRule::DEFAULT_PAYCHECK_CYCLE }

    after(:create) do |pi, evaluator|
      evaluator.disbursements.each { |d| pi.automation_disbursements.create(d) }
    end

    trait :skip_payday_generation do
      after(:build) do |pr|
        pr.define_singleton_method(:create_payday_instances) { true }
      end
    end
  end
end
