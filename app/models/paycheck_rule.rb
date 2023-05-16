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
class PaycheckRule < ApplicationRecord
  DEFAULT_PAYCHECK_CYCLE = 'a'

  belongs_to :paycheck
  belongs_to :deleter, polymorphic: true, optional: true
  has_many :payday_instances

  scope :not_deleted,
        -> {
          joins(:paycheck).where(deleted_at: nil).merge(Paycheck.not_deleted)
        }
  scope :active,
        -> { joins(:paycheck).where(deleted_at: nil).merge(Paycheck.active) }

  def deleted?
    deleted_at.present?
  end
end
