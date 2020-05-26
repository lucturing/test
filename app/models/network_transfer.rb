# == Schema Information
#
# Table name: network_transfers
#
#  id              :bigint           not null, primary key
#  amount_in_cents :integer          not null
#  initiator_type  :string           not null
#  source_type     :string           not null
#  status          :string           default("pending"), not null
#  target_type     :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  initiator_id    :integer          not null
#  source_id       :integer          not null
#  target_id       :integer          not null
#
# Indexes
#
#  index_network_transfers_on_initiator_id_and_initiator_type  (initiator_id,initiator_type)
#  index_network_transfers_on_source_id_and_source_type        (source_id,source_type)
#  index_network_transfers_on_status                           (status)
#  index_network_transfers_on_target_id_and_target_type        (target_id,target_type)
#

class NetworkTransfer < ApplicationRecord
  belongs_to :source, polymorphic: true
  belongs_to :target, polymorphic: true
  belongs_to :initiator, polymorphic: true

  validates_presence_of :source_id,
                        :source_type,
                        :target_id,
                        :target_type,
                        :initiator_id,
                        :initiator_type,
                        :amount_in_cents,
                        :status

  def process
    return false unless persisted?
    Transfers::NetworkHandler.new(network_transfer: self).process
  end
end
