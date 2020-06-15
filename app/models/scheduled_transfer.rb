# == Schema Information
#
# Table name: scheduled_transfers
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
#  creator_id      :integer
#  deleted_by_id   :integer
#  from_id         :integer          not null
#  to_id           :integer          not null
#
# Indexes
#
#  index_scheduled_transfers_on_frequency              (frequency)
#  index_scheduled_transfers_on_from_id_and_from_type  (from_id,from_type)
#  index_scheduled_transfers_on_to_id_and_to_type      (to_id,to_type)
#

class ScheduledTransfer < ApplicationRecord
  belongs_to :from, polymorphic: true
  belongs_to :to, polymorphic: true

  has_many :transfers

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
end
