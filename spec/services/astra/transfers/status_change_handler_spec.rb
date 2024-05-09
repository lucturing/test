require 'rails_helper'

RSpec.describe Astra::Transfers::StatusChangeHandler do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  let(:astra_transfer) do
    create :astra_transfer, :with_transfer, creator: user, account: account
  end
  let(:transfer) { astra_transfer.astra_routine.transfer }
  subject { described_class.new(astra_transfer: astra_transfer) }

  describe '#process' do
    context 'happy path' do
      pending
    end

    context 'when the transfer is canceled upstream' do
      before do
        astra_transfer.update(
          status: AstraTransfer::CANCELED_STATUS,
          failure_reason: '51 - Insufficient Funds'
        )
      end

      it 'cancels with the correct error message' do
        expect { subject.process }.to change { transfer.reload.status }
          .from('hold')
          .to('canceled')
        expect(transfer.error_message).to eq(
          Astra::Transfers::ErrorCode::DEFAULT_ERROR_MESSAGE
        )
      end

      context 'fraud suspected' do
        before do
          astra_transfer.update(
            failure_reason: '43 - Stolen Card',
            status: AstraTransfer::CANCELED_STATUS
          )
        end

        it 'cancels with the correct error message' do
          expect { subject.process }.to change { transfer.reload.status }
            .from('hold')
            .to('canceled')
          expect(transfer.error_message).to eq(
            Astra::Transfers::ErrorCode::DEFAULT_ERROR_MESSAGE
          )
        end

        it 'sends a page to CX' do
          expect(Canary::Escalations::Cx).to receive(:notify)
          subject.process
        end
      end
    end
  end
end
