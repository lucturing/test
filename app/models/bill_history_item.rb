# == Schema Information
#
# Table name: bill_history_items
#
#  id              :bigint
#  amount_in_cents :bigint
#  date            :datetime
#  item_type       :text
#  name            :string
#  status          :text
#  bill_id         :bigint
#  bill_payment_id :bigint
#  category_id     :integer
#  owner_id        :bigint
#  subaccount_id   :integer
#  tran_id         :bigint
#
class BillHistoryItem < ApplicationRecord
  TRANSACTION_TYPE = 'transaction'
  BILL_PAYMENT_TYPE = 'bill_payment'

  scope :past_due,
        ->(timezone: nil) {
          where(
            'date < ?',
            Time
              .current
              .in_time_zone(timezone || User::DEFAULT_TIMEZONE)
              .to_date
          )
        }
  scope :for_pagination,
        ->(timezone: nil) {
          from_bill_payment.past_due(timezone: timezone).or(from_tran)
        }
  scope :from_tran, -> { where(item_type: TRANSACTION_TYPE) }
  scope :from_bill_payment, -> { where(item_type: BILL_PAYMENT_TYPE) }

  def readonly?
    true
  end

  def skipped?
    status == 'skipped'
  end

  belongs_to :bill
  belongs_to :bill_payment, optional: true
  belongs_to :tran, optional: true
  belongs_to :category, optional: true
  belongs_to :user, foreign_key: :owner_id, optional: true
  belongs_to :bill_reserve, foreign_key: :subaccount_id, optional: true
end
