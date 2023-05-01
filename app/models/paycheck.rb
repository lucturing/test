# == Schema Information
#
# Table name: paychecks
#
#  id              :bigint           not null, primary key
#  activated_at    :datetime
#  amount_in_cents :integer
#  day_one         :integer          not null
#  day_two         :integer
#  deleted_at      :datetime
#  frequency       :string           not null
#  name            :string
#  starts_on       :date
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  account_id      :bigint           not null
#  creator_id      :bigint           not null
#  owner_id        :bigint
#
# Indexes
#
#  index_paychecks_on_account_id  (account_id)
#  index_paychecks_on_creator_id  (creator_id)
#  index_paychecks_on_owner_id    (owner_id)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (creator_id => users.id)
#  fk_rails_...  (owner_id => users.id)
#
class Paycheck < ApplicationRecord
  has_many :paycheck_rules, dependent: :destroy
  has_many :payday_instances, dependent: :destroy

  scope :active, -> { where(deleted_at: nil) }
end
