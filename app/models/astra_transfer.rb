# == Schema Information
#
# Table name: astra_transfers
#
#  id                        :bigint           not null, primary key
#  amount_in_cents           :integer          not null
#  astra_settlement_reason   :string
#  astra_updated_at          :datetime
#  estimated_clearing_date   :datetime
#  failure_reason            :string
#  initiated_at              :datetime
#  payment_type              :string
#  routine_name              :string
#  routine_type              :string
#  status                    :string           not null
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  astra_destination_id      :string           not null
#  astra_destination_user_id :string
#  astra_id                  :string           not null
#  astra_routine_id          :integer
#  astra_source_id           :string           not null
#  client_correlation_id     :string
#  routine_id                :string
#
# Indexes
#
#  index_astra_transfers_on_astra_id          (astra_id) UNIQUE
#  index_astra_transfers_on_astra_routine_id  (astra_routine_id)
#
class AstraTransfer < ApplicationRecord
  include Astra::Vaultable

  CANCELED_STATUS = 'cancelled' # yes, they use two l's
  FAILED_STATUS = 'failed'
  PENDING_STATUS = 'pending'
  PROCESSED_STATUS = 'processed'

  CANCELLATION_STATUSES = [CANCELED_STATUS, FAILED_STATUS].freeze

  belongs_to :astra_routine, optional: true
  has_one :transfer, through: :astra_routine

  def withdrawal?
    return false if astra_source_id.blank? || transfer.blank?

    transfer.account.account_ownerships.exists?(astra_id: astra_source_id)
  end

  def deposit?
    return false if astra_destination_id.blank? || transfer.blank?

    ::Counterparty.internal.exists?(
      creator: transfer.creator,
      astra_id: astra_destination_id
    )
  end

  def upstream_data
    response =
      vault_client.astra_transfers_api.get(
        id: astra_id,
        access_token: creator.astra_access_token
      )
    return response.data if response.success?
  end

  def creator
    @creator ||= astra_routine&.transfer&.creator
  end
end
