# == Schema Information
#
# Table name: deferred_transfers
#
#  id                   :bigint           not null, primary key
#  amount_in_cents      :integer          not null
#  creator_type         :string           not null
#  error_message        :string
#  expired_at           :datetime
#  from_type            :string           not null
#  processed_at         :datetime
#  resolved_object_type :string
#  status               :string           default("pending"), not null
#  trigger              :string           not null
#  trigger_object_type  :string           not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  creator_id           :integer          not null
#  from_id              :integer          not null
#  resolved_object_id   :integer
#  trigger_object_id    :integer          not null
#
# Indexes
#
#  deferred_resolved_object                           (resolved_object_type,resolved_object_id)
#  deferred_trigger_obj                               (trigger_object_id,trigger_object_type)
#  index_deferred_transfers_on_from_id_and_from_type  (from_id,from_type)
#
class DeferredTransfer < ApplicationRecord
  EXPIRY_DAYS = 5
  PERSONAL_ACCOUNT_OPEN = 'personal_account_open'
  SUPPORTED_TRIGGERS = [PERSONAL_ACCOUNT_OPEN]
  belongs_to :creator, polymorphic: true
  belongs_to :from, polymorphic: true
  belongs_to :trigger_object, polymorphic: true
  belongs_to :resolved_object, polymorphic: true, optional: true

  validates :trigger, inclusion: { in: SUPPORTED_TRIGGERS }, presence: true

  scope :unprocessed, -> { where(processed_at: nil) }
  scope :unexpired, -> { where(expired_at: nil) }
  scope :not_canceled, -> { where.not(status: 'canceled') }

  scope :processable, -> { unprocessed.unexpired.not_canceled }
  scope :expirable,
        -> {
          processable.where(
            'created_at <= ?',
            EXPIRY_DAYS.days.ago.beginning_of_day
          )
        }
end
