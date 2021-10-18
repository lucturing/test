# == Schema Information
#
# Table name: transfer_digests
#
#  id           :bigint           not null, primary key
#  delivered_at :datetime
#  obj_ids      :text             default([]), not null, is an Array
#  process_date :date             not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  user_id      :bigint           not null
#
# Indexes
#
#  index_transfer_digests_on_user_id                   (user_id)
#  index_transfer_digests_on_user_id_and_process_date  (user_id,process_date) UNIQUE
#
require 'rails_helper'

RSpec.describe TransferDigest, type: :model do
  let(:user) { create(:user, :with_account) }
  let!(:digest) do
    create(:transfer_digest, user: user, process_date: Date.current)
  end

  describe '.undelivered' do
    it 'returns the appropriate digests' do
      expect(described_class.undelivered.to_a).to eq [digest]
    end
  end

  describe '.enqueue_ready_for_delivery' do
    it 'enqueues a job for ready digests' do
      expect(Mailers::TransferDigestMailerJob).to receive(:perform_later).with(
        id: digest.id
      )
      described_class.enqueue_ready_for_delivery
    end
  end

  describe '#transfers' do
    it 'returns uncancelled transfers that are for the digest by the creator' do
      transfer =
        create(
          :transfer,
          from: create(:counterparty, creator: user),
          to: user.main_account,
          amount_in_cents: 10,
          process_on: Date.current,
          creator: user
        )

      cancelled_transfer =
        create(
          :transfer,
          from: create(:counterparty, creator: user),
          to: user.main_account,
          amount_in_cents: 11,
          status: Transfer::CANCELED_STATUS,
          process_on: Date.current,
          creator: user
        )
      digest.update(obj_ids: [transfer.id, cancelled_transfer.id])
      expect(digest.transfers.to_a).to eq [transfer]
    end
  end

  describe '#deliver' do
    it 'does nothing if the digest was already delivered' do
      digest.update(delivered_at: Time.now.utc)
      expect(digest.deliver).to eq false
    end
  end
end
