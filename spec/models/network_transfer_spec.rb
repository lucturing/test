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

require 'rails_helper'

RSpec.describe NetworkTransfer, type: :model do
  let(:owner) { create(:user) }
  let(:xfer) do
    create(
      :network_transfer,
      source: create(:goal, user_ids: [owner.id], creator: owner),
      target: create(:goal, user_ids: [owner.id], creator: owner),
      initiator: owner,
      amount_in_cents: 100
    )
  end

  describe '#process' do
    it 'returns false and doesnt process if not persisted' do
      expect(Transfers::NetworkHandler).to_not receive(:new)
      expect(NetworkTransfer.new.process).to eq false
    end

    it 'delegates processing to the network handler' do
      handler = Transfers::NetworkHandler.new(network_transfer: xfer)
      expect(handler).to receive(:process)
      expect(Transfers::NetworkHandler).to receive(:new).with(
        network_transfer: xfer
      ).and_return handler
      xfer.process
    end
  end
end
