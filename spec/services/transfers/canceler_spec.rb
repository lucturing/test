require 'rails_helper'

RSpec.describe Transfers::Canceler, :include_vault_client do
  let(:user) { create(:user, :registered_with_astra) }
  let(:account) { create(:account, owners: [user]) }
  let(:goal) { create(:goal, creator: user, account: account) }
  let(:cp) { create(:counterparty, account: account, creator: user) }
  let(:xfer) do
    create :transfer, creator: user, account: account, to: goal, from: cp
  end

  subject { described_class.new(transfer: xfer) }

  describe '#process' do
    context 'for an ACH transfer' do
      context 'when the transfer has a TP id' do
        it 'cancels the transfer in TP'
      end
    end

    context 'for a card-to-card transfer' do
      let(:xfer) do
        create :transfer, :astra_deposit, creator: user, account: account
      end
      let!(:astra_transfer) do
        create(
          :astra_transfer,
          astra_routine: xfer.astra_routine,
          astra_id: 'astra-bo-bastra-123'
        )
      end

      it 'cancels the transfer in Astra' do
        expect(vault_client.astra_transfers_api).to receive(:cancel).with(
          access_token: user.astra_access_token,
          id: astra_transfer.astra_id
        )

        subject.process
      end
    end
  end
end
