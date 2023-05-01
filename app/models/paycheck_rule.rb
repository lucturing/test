# == Schema Information
#
# Table name: paycheck_rules
#
#  id             :bigint           not null, primary key
#  deleted_at     :datetime
#  disbursements  :jsonb            not null
#  paycheck_cycle :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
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
class PaycheckRule < ApplicationRecord
  belongs_to :paycheck
  has_many :payday_instances
  scope :active,
        -> { joins(:paycheck).where(deleted_at: nil).merge(Paycheck.active) }
end
