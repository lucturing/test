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
  after_save :send_underfunded_notification,
             if: :saved_change_to_balance_in_cents?

  def nickname
    bill.name
  end

  def send_underfunded_notification
    return unless bill.underfunded_breadline?

    bill
      .account
      .owners
      .select(&:team_member?)
      .each do |user|
        ActivityEvent.create(
          user: user,
          event: Activity::Bills::Underfunded::EVENT,
          meta: {
            bill_id: bill.id,
            team_id: bill.account.team.id
          }
        )
      end
  end
end
