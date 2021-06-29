require 'rails_helper'

RSpec.describe Transfers::Handlers::ExternalBook do
  let(:from) { create(:account, name: 'DDA', tp_id: 'acct_1') }
  let(:to) { create(:account, name: 'FBO', tp_id: 'acct_2') }
  let(:user) { from.users.first }
  let(:xfer) do
    create(
      :transfer,
      from: from,
      to: to,
      creator: user,
      amount_in_cents: 10_000,
      process_on: Date.current
    )
  end
  let!(:ao) { to.account_ownerships.create(user: user, role: 'owner') }

  let(:subject) { described_class.new(transfer: xfer) }

  describe 'initialize' do
    it 'expects a transfer transfer argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#validate_transfer' do
    context 'an account to account transfer' do
      it 'raises an error if the user cant transfer between accounts' do
        ao.destroy!
        expect { subject.validate_transfer }.to raise_error(
          Transfers::ProcessingError,
          'transfer creator does not have permission to transfer between those accounts'
        )
        expect(
          xfer.reload.error_message
        ).to eq 'transfer creator does not have permission to transfer between those accounts'
        expect(xfer.canceled_at).to_not eq nil
        expect(xfer.canceled_by_user).to eq false
      end
    end
  end

  describe '#process' do
    context 'an account to an account transfer' do
      it 'validates the transfer' do
        expect(subject).to receive(
          :validate_transfer
        ).and_raise Transfers::ProcessingError
        expect { subject.process }.to raise_error Transfers::ProcessingError
      end

      it 'creates the book via vault' do
        expect(xfer.vault_client.book_api).to receive(:create).with(
          idempotency_key: xfer.idempotency_key,
          params: {
            from_account_id: from.external_id,
            to_account_id: to.external_id,
            amount: '100.00',
            description: ''
          }
        ).and_return Vault::Responses::TreasuryPrime.new(
                                                                                                                                                                                        OpenStruct
                                                                                                                                                                                          .new(
                                                                                                                                                                                          status:
                                                                                                                                                                                            200,
                                                                                                                                                                                          body: {
                                                                                                                                                                                            status:
                                                                                                                                                                                              'pending',
                                                                                                                                                                                            id:
                                                                                                                                                                                              'book_1'
                                                                                                                                                                                          }.to_json
                                                                                                                                                                                        )
                                                                                                                                                                                      )

        subject.process
        expect(xfer.reload.status).to eq 'pending'
        expect(xfer.tp_id).to eq 'book_1'
      end
    end
  end
end
