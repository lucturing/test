# == Schema Information
#
# Table name: payday_instances
#
#  id               :bigint           not null, primary key
#  disbursements    :jsonb            not null
#  process_on       :date
#  processed_at     :datetime
#  results          :jsonb            not null
#  status           :string           default("pending"), not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  paycheck_id      :bigint           not null
#  paycheck_rule_id :bigint           not null
#
# Indexes
#
#  index_payday_instances_on_paycheck_id       (paycheck_id)
#  index_payday_instances_on_paycheck_rule_id  (paycheck_rule_id)
#
# Foreign Keys
#
#  fk_rails_...  (paycheck_id => paychecks.id)
#  fk_rails_...  (paycheck_rule_id => paycheck_rules.id)
#
class PaydayInstance < ApplicationRecord
  belongs_to :paycheck
  belongs_to :paycheck_rule

  def processable_disbursements
    disbursements.presence || paycheck_rule.disbursements
  end
end
