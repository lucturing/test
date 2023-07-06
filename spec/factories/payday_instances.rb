# == Schema Information
#
# Table name: payday_instances
#
#  id                       :bigint           not null, primary key
#  deprecated_disbursements :jsonb
#  deprecated_results       :jsonb            not null
#  manual_processor_type    :string
#  matched_nsf_tran_ids     :text             default([]), not null, is an Array
#  process_on               :date
#  processed_at             :datetime
#  status                   :string           default("pending"), not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  manual_processor_id      :integer
#  paycheck_id              :bigint           not null
#  paycheck_rule_id         :bigint           not null
#  tran_id                  :integer
#
# Indexes
#
#  index_payday_instances_on_paycheck_id                      (paycheck_id)
#  index_payday_instances_on_paycheck_rule_id                 (paycheck_rule_id)
#  index_payday_instances_on_paycheck_rule_id_and_process_on  (paycheck_rule_id,process_on) UNIQUE
#  index_payday_instances_on_tran_id                          (tran_id)
#
# Foreign Keys
#
#  fk_rails_...  (paycheck_id => paychecks.id)
#  fk_rails_...  (paycheck_rule_id => paycheck_rules.id)
#
FactoryBot.define do
  factory :payday_instance do
    transient { disbursements { [] } }

    after(:create) do |pi, evaluator|
      evaluator.disbursements.each { |d| pi.automation_disbursements.create(d) }
    end

    trait :with_paycheck do
      process_on { 1.week.from_now }
      transient do
        account { create(:account) }
        goal { create(:goal, account: account) }
        disbursements { [{ amount_in_cents: 10_00, target: goal }] }
      end
      paycheck_rule do
        create(:paycheck_rule, paycheck: create(:paycheck, account: account))
      end
    end

    trait :historical do
      transient do
        account { create(:account) }
        goal { create(:goal, account: account) }
      end
      process_on { 1.week.ago }
      processed_at { 1.week.ago }
      status { PaydayInstance::SENT }

      after(:create) do |pi|
        (pi.disbursements.presence || pi.paycheck_rule.disbursements)
          .each do |d|
          to_class = d['to_type'].try(:constantize)
          to = to_class.respond_to?(:find) ? to_class.find(d['to_id']) : nil
          next if to.nil?
          create(
            :transfer,
            account: pi.paycheck.account,
            creator: pi.paycheck.creator,
            transaction_appeared_at: pi.processed_at,
            process_on: pi.process_on,
            processed_at: pi.processed_at,
            status: Transfer::SENT_STATUS,
            source: pi,
            from: pi.paycheck.account,
            to: to,
            amount_in_cents: d['amount_in_cents']
          )
        end
      end
    end
  end
end
