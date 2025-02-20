# == Schema Information
#
# Table name: subaccounts
#
#  id                           :bigint           not null, primary key
#  archived_at                  :datetime
#  autosave_after_completed     :boolean          default(FALSE)
#  balance_in_cents             :integer          default(0)
#  balance_in_cents_at_close    :integer
#  completed_at                 :datetime
#  emoji                        :string
#  funded_full_at               :datetime
#  funded_half_at               :datetime
#  funded_quarter_at            :datetime
#  funded_three_quarters_at     :datetime
#  nickname                     :string           not null
#  purpose                      :string           not null
#  skip_milestone_notifications :boolean          default(FALSE)
#  soft_archived_at             :datetime
#  target_amount_in_cents       :integer
#  target_date                  :date
#  type                         :string
#  created_at                   :datetime         not null
#  updated_at                   :datetime         not null
#  account_id                   :integer          not null
#  archiver_id                  :integer
#  bill_id                      :bigint
#  creator_id                   :integer          not null
#
# Indexes
#
#  index_subaccounts_on_account_id        (account_id)
#  index_subaccounts_on_archived_at       (archived_at)
#  index_subaccounts_on_bill_id           (bill_id)
#  index_subaccounts_on_completed_at      (completed_at)
#  index_subaccounts_on_soft_archived_at  (soft_archived_at)
#  index_subaccounts_on_target_date       (target_date)
#

class BillReserve < Subaccount
  PURPOSE = 'bill_reserve'
  belongs_to :bill

  delegate :emoji, to: :bill
  after_save :update_bill_reserve_onboarding_status,
             if: :should_update_bill_reserve_onboarding_status?
  def nickname
    bill.name
  end

  def should_update_bill_reserve_onboarding_status?
    saved_change_to_balance_in_cents? ||
      saved_change_to_soft_archived_at? ||
      saved_change_to_archived_at?
  end

  def update_bill_reserve_onboarding_status
    account.users.each do |user|
      user.update_bill_reserve_onboarding_status(account)
    end
  end
end
