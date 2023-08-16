# == Schema Information
#
# Table name: automation_rules
#
#  id                       :bigint           not null, primary key
#  automation_cycle         :string           not null
#  deleted_at               :datetime
#  deleter_type             :string
#  deprecated_disbursements :jsonb
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  automation_id            :bigint           not null
#  deleter_id               :integer
#
# Indexes
#
#  index_automation_rules_on_automation_id  (automation_id)
#
# Foreign Keys
#
#  fk_rails_...  (automation_id => automations.id)
#
FactoryBot.define do
  factory :automation_rule do
    transient { disbursements { [] } }

    automation_cycle { AutomationRule::DEFAULT_AUTOMATION_CYCLE }

    after(:create) do |pi, evaluator|
      evaluator.disbursements.each { |d| pi.automation_disbursements.create(d) }
    end

    trait :skip_payday_generation do
      after(:build) do |pr|
        pr.define_singleton_method(:create_automation_instances) { true }
      end
    end
  end
end
