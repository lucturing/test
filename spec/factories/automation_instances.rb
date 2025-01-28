# == Schema Information
#
# Table name: automation_instances
#
#  id                       :bigint           not null, primary key
#  deprecated_disbursements :jsonb
#  deprecated_results       :jsonb            not null
#  error_message            :string
#  fallback_amount_in_cents :integer
#  fallback_used            :boolean          default(FALSE), not null
#  manual_processor_type    :string
#  matched_nsf_tran_ids     :text             default([]), not null, is an Array
#  notifications_sent_at    :datetime
#  process_on               :date             not null
#  processed_at             :datetime
#  status                   :string           default("pending"), not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  automation_id            :bigint           not null
#  automation_rule_id       :bigint           not null
#  manual_processor_id      :integer
#  tran_id                  :integer
#
# Indexes
#
#  index_automation_instances_on_automation_id                      (automation_id)
#  index_automation_instances_on_automation_rule_id                 (automation_rule_id)
#  index_automation_instances_on_automation_rule_id_and_process_on  (automation_rule_id,process_on) UNIQUE
#  index_automation_instances_on_notifications_sent_at              (notifications_sent_at)
#  index_automation_instances_on_tran_id                            (tran_id)
#
# Foreign Keys
#
#  fk_rails_...  (automation_id => automations.id)
#  fk_rails_...  (automation_rule_id => automation_rules.id)
#
FactoryBot.define do
  factory :automation_instance do
    transient do
      disbursements { [] }
      account { create(:account) }
    end

    after(:create) do |pi, evaluator|
      evaluator.disbursements.each { |d| pi.automation_disbursements.create(d) }
    end

    trait :with_paycheck do
      process_on { 1.week.from_now }
      transient do
        goal { create(:goal, account: account) }
        disbursements { [{ amount_in_cents: 10_00, target: goal }] }
      end
      automation_rule do
        create(
          :automation_rule,
          :skip_payday_generation,
          automation: create(:automation, account: account)
        )
      end
    end

    trait :with_automation do
      process_on { 1.day.from_now }
      transient do
        goal { create(:goal, account: account) }
        disbursements { [{ amount_in_cents: 10_00, target: goal }] }
      end
      automation { create(:automation, account: account) }
      automation_rule do
        create(
          :automation_rule,
          :skip_payday_generation,
          automation: automation
        )
      end
    end

    trait :historical do
      transient { goal { create(:goal, account: account) } }
      process_on { 1.week.ago }
      processed_at { 1.week.ago }
      status { AutomationInstance::SENT }

      after(:create) do |ai|
        (ai.disbursements.presence || ai.automation_rule.disbursements)
          .each do |d|
          to_class = d['to_type'].try(:constantize)
          to = to_class.respond_to?(:find) ? to_class.find(d['to_id']) : nil
          next if to.nil?
          create(
            :transfer,
            account: ai.automation.account,
            creator: ai.automation.creator,
            transaction_appeared_at: ai.processed_at,
            process_on: ai.process_on,
            processed_at: ai.processed_at,
            status: Transfer::SENT_STATUS,
            source: ai,
            from: ai.automation.account,
            to: to,
            amount_in_cents: d['amount_in_cents']
          )
        end
      end
    end
  end
end
