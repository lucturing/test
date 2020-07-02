# == Schema Information
#
# Table name: transfers
#
#  id                    :bigint           not null, primary key
#  amount_in_cents       :integer          not null
#  canceled_at           :datetime
#  canceled_by_user      :boolean          default(FALSE)
#  creator_type          :string           not null
#  from_type             :string           not null
#  process_at            :datetime
#  processed_at          :datetime
#  service               :string           not null
#  status                :string           default("hold"), not null
#  to_type               :string           not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  creator_id            :integer          not null
#  from_id               :integer          not null
#  recurring_transfer_id :integer
#  to_id                 :integer          not null
#  tp_id                 :string
#
# Indexes
#
#  index_transfers_on_canceled_at                  (canceled_at)
#  index_transfers_on_creator_id_and_creator_type  (creator_id,creator_type)
#  index_transfers_on_from_id_and_from_type        (from_id,from_type)
#  index_transfers_on_process_at                   (process_at)
#  index_transfers_on_processed_at                 (processed_at)
#  index_transfers_on_recurring_transfer_id        (recurring_transfer_id)
#  index_transfers_on_status                       (status)
#  index_transfers_on_to_id_and_to_type            (to_id,to_type)
#  index_transfers_on_tp_id                        (tp_id)
#

class Transfer < ApplicationRecord
  belongs_to :from, polymorphic: true
  belongs_to :to, polymorphic: true
  belongs_to :recurring_transfer, optional: true
  belongs_to :creator, optional: true, polymorphic: true

  validates_presence_of :from_id,
                        :from_type,
                        :to_id,
                        :to_type,
                        :amount_in_cents,
                        :service,
                        :creator_id,
                        :creator_type

  IN_NETWORK_KEY = 'in-network'
  OUT_NETWORK_KEY = 'out-of-network'

  SUBMITTED_STATUSES = %w[pending canceled processing sent returned]

  scope :unprocessed,
        -> { where(processed_at: nil).where.not(status: SUBMITTED_STATUSES) }

  def self.enqueue_ready_transfers
    unprocessed.where('process_at <= ?', Time.now.utc).pluck(:id).map do |id|
      Transfers::SubmittalJob.perform_later(transfer_id: id)
    end
  end

  def in_network?
    !out_of_network?
  end

  def out_of_network?
    network_type == OUT_NETWORK_KEY
  end

  def network_type
    if [from_type, to_type].include? 'Counterparty'
      OUT_NETWORK_KEY
    else
      IN_NETWORK_KEY
    end
  end

  def enqueue
    # hook transfer processor here
  end

  def direction
    to == 'Counterparty' ? 'debit' : 'credit'
  end
end
