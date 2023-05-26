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
#  tran_id          :integer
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
require 'rails_helper'

RSpec.describe PaydayInstance, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
