require 'rails_helper'

RSpec.describe Transfers::Handlers::ExternalBook do
  let(:from) { create(:account, name: 'DDA', tp_id: 'acct_1') }
  let(:to) { create(:account, name: 'FBO', tp_id: 'acct_2') }
  let(:from_bill_reserve) do
    create(:bill_reserve, account: from, creator: from.users.first)
  end
  let(:from_goal) { create(:goal, account: from, creator: from.users.first) }
  let(:to_goal) { create(:goal, account: to, creator: to.users.first) }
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

  describe '#validate_permissions' do
    context 'an account to account transfer' do
      it 'raises an error if the user cant transfer between accounts' do
        ao.destroy!
        expect { subject.validate_permissions }.to raise_error(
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

    context 'a goal cross account transfer' do
      let(:xfer) do
        create(
          :transfer,
          from: from_goal,
          to: to,
          creator: user,
          amount_in_cents: 10_000,
          process_on: Date.current
        )
      end
      it 'raises an error if the user cant transfer between accounts' do
        ao.destroy!
        expect { subject.validate_permissions }.to raise_error(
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

    context 'a bill_reserve cross account transfer' do
      let(:xfer) do
        create(
          :transfer,
          from: from_bill_reserve,
          to: to,
          creator: user,
          amount_in_cents: 10_000,
          process_on: Date.current
        )
      end
      it 'raises an error if the user cant transfer between accounts' do
        ao.destroy!
        expect { subject.validate_permissions }.to raise_error(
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

    context 'an account to cross-account goal transfer' do
      let(:xfer) do
        create(
          :transfer,
          from: from,
          to: to_goal,
          creator: user,
          amount_in_cents: 10_000,
          process_on: Date.current
        )
      end
      it 'raises an error if the user cant transfer between accounts' do
        ao.destroy!
        expect { subject.validate_permissions }.to raise_error(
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
      let(:good_response) do
        Vault::Responses::TreasuryPrime.new(
          OpenStruct.new(
            status: 200,
            body: { status: 'pending', id: 'book_1' }.to_json
          )
        )
      end
      it 'validates the transfer' do
        expect(subject).to receive(:validate_transfer)
        expect(subject).to receive(:validate_external_book)
        expect(subject).to receive(:validate_permissions)
        allow_any_instance_of(Vault::Interfaces::Treasury::Book).to receive(
          :create
        ).and_return good_response
        subject.process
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
        ).and_return good_response
        subject.process
        expect(xfer.reload.status).to eq 'pending'
        expect(xfer.tp_id).to eq 'book_1'
      end
    end
  end
end
