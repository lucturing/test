# == Schema Information
#
# Table name: recurring_transfers
#
#  id              :bigint           not null, primary key
#  amount_in_cents :integer          not null
#  day_one         :integer
#  day_two         :integer
#  deleted_at      :datetime
#  frequency       :string           not null
#  from_type       :string           not null
#  month_one       :integer
#  month_two       :integer
#  to_type         :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  creator_id      :integer          not null
#  deleted_by_id   :integer
#  from_id         :integer          not null
#  to_id           :integer          not null
#
# Indexes
#
#  index_recurring_transfers_on_creator_id             (creator_id)
#  index_recurring_transfers_on_frequency              (frequency)
#  index_recurring_transfers_on_from_id_and_from_type  (from_id,from_type)
#  index_recurring_transfers_on_to_id_and_to_type      (to_id,to_type)
#

class RecurringTransfer < ApplicationRecord
  belongs_to :from, polymorphic: true
  belongs_to :to, polymorphic: true
  belongs_to :creator, class_name: 'User', optional: true

  has_many :transfers

  validates_presence_of :amount_in_cents,
                        :frequency,
                        :from_type,
                        :from_id,
                        :to_type,
                        :to_id,
                        :creator_id

  VALID_RELATIONSHIP_CLASSES = %w[Counterparty Account Goal]

  FREQUENCY_OPTIONS = %w[
    onetime
    weekly
    every_other_week
    semi_monthly
    monthly
    semi_yearly
    yearly
  ]
  validates :frequency, inclusion: FREQUENCY_OPTIONS

  def next_transfer
    transfers.order_by(process_at: :desc).first
  end
end
