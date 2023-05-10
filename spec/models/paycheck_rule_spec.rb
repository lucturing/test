# == Schema Information
#
# Table name: paycheck_rules
#
#  id             :bigint           not null, primary key
#  deleted_at     :datetime
#  deleter_type   :string
#  disbursements  :jsonb            not null
#  paycheck_cycle :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  deleter_id     :integer
#  paycheck_id    :bigint           not null
#
# Indexes
#
#  index_paycheck_rules_on_paycheck_id  (paycheck_id)
#
# Foreign Keys
#
#  fk_rails_...  (paycheck_id => paychecks.id)
#
require 'rails_helper'

RSpec.describe PaycheckRule, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
