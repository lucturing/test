require 'rails_helper'

RSpec.describe Transfers::Handlers::GoalAndCounterparty do
  let(:account) { create(:account, tp_id: '321cba') }
  let(:user) { account.users.first }
  let(:goal) do
    create(:goal, account: account, users: account.users, creator: user)
  end
  let(:cp) { create(:counterparty, creator: user, tp_id: 'abc123') }

  let!(:xfer) do
    Transfer.create(
      from: goal,
      to: cp,
      service: 'standard',
      amount_in_cents: 10_000,
      process_on: Date.today,
      creator: user,
      idempotency_key: '123',
      account: account
    )
  end

  before do
    AccessibleCounterparty.create(
      user: user, counterparty: cp, added_by_id: user.id
    )
  end

  let(:subject) { described_class.new(transfer: xfer) }

  describe '#new' do
    it 'expects a transfer to be provided' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#validate_transfer' do
    it 'doesnt raise any errors if there are none' do
      expect { subject.validate_transfer }.to_not raise_error
    end

    it 'raises an error if the transfer has already been processed' do
      xfer.update(processed_at: Time.now.utc)
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        "Transfer #{xfer.id} has already been processed"
      )
    end

    it 'raises an error if the associated account cant be found' do
      account.destroy
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        "Transfer #{xfer.id} could not locate the account to use"
      )
      expect(xfer.reload.error_message).to eq 'could not locate account'
      expect(xfer.canceled_at).to_not eq nil
      expect(xfer.canceled_by_user).to eq false
    end

    it 'raises an error if the "from" is nil' do
      xfer.from = nil
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        "'from' must be an Subaccount or a Counterparty"
      )
    end

    it 'raises an error if the "from" is a account' do
      xfer.from = account
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        "'from' must be an Subaccount or a Counterparty"
      )
      expect(xfer.reload.error_message).to eq 'invalid from_type'
      expect(xfer.canceled_at).to_not eq nil
      expect(xfer.canceled_by_user).to eq false
    end

    it 'raises an error if the "to" is nil' do
      xfer.to = nil
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        "'to' must be an Subaccount or a Counterparty"
      )
    end

    it 'raises an error if the "to" is a account' do
      xfer.to = account
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        "'to' must be an Subaccount or a Counterparty"
      )
      expect(xfer.reload.error_message).to eq 'invalid to_type'
      expect(xfer.canceled_at).to_not eq nil
      expect(xfer.canceled_by_user).to eq false
    end
  end

  describe '#create_params' do
    it 'returns the expected hash for a credit transfer' do
      expect(subject.create_params).to eq(
        {
          account_id: '321cba',
          amount: '100.00',
          counterparty_id: 'abc123',
          direction: 'credit',
          sec_code: Transfer::DEFAULT_SEC_CODE,
          service: 'standard'
        }
      )
    end

    it 'returns the expected hash for a debit transfer' do
      xfer.update(from: cp, to: goal)
      expect(subject.create_params).to eq(
        {
          account_id: '321cba',
          amount: '100.00',
          counterparty_id: 'abc123',
          direction: 'debit',
          sec_code: Transfer::DEFAULT_SEC_CODE,
          service: 'standard'
        }
      )
    end
  end

  describe '#process' do
    before do
      allow_any_instance_of(HiddenTemple::Ach).to receive(
        :online?
      ).and_return false
    end

    let(:good_mock_response) do
      Vault::Responses::TreasuryPrime.new(
        OpenStruct.new(
          status: 200,
          body: { id: 'good_treasury_id', status: 'pending' }.to_json
        )
      )
    end

    before do
      allow_any_instance_of(Vault::Client).to receive_message_chain(
        :ach_api,
        :create
      ).and_return good_mock_response
    end

    it 'ensures the transfer is validated first' do
      expect(subject).to receive(:validate_transfer)
      subject.process
    end

    it 'ensures the counterparty is validated first' do
      expect(subject).to receive(:validate_counterparty)
      subject.process
    end

    it 'puts the transfer into a submitting state' do
      expect(subject).to receive(:handle_response).and_return true
      subject.process
      expect(xfer.reload.status).to eq 'submitting'
    end

    it 'returns the transfer object' do
      r = subject.process
      expect(r.id).to eq xfer.id
    end

    it 'makes a call to Hidden Temple to register the ACH' do
      ht = HiddenTemple::Ach.new(transfer: xfer)
      expect(ht).to receive(:online?).and_return true
      expect(ht).to receive(:create)
      expect(HiddenTemple::Ach).to receive(:new).with(
        transfer: xfer
      ).and_return ht
      subject.process
    end
  end

  describe 'validate_counterparty' do
    it 'cancels the transfer if the counterparty isnt registed in tp' do
      cp.update(tp_id: nil)
      expect {
        subject.validate_counterparty
      }.to raise_error Transfers::ProcessingError
      expect(xfer.reload.status).to eq 'canceled'
      expect(xfer.processed_at).to_not eq nil
      expect(xfer.canceled_by_user).to eq false
      expect(xfer.canceled_at).to_not eq nil
      expect(xfer.error_message).to eq 'counterparty not registered with TP'
    end
  end

  describe '#handle_response' do
    let(:good_mock_response) do
      Vault::Responses::TreasuryPrime.new(
        OpenStruct.new(
          status: 200,
          body: { id: 'good_treasury_id', status: 'pending' }.to_json
        )
      )
    end

    let(:bad_mock_response) do
      Vault::Responses::TreasuryPrime.new(
        OpenStruct.new(status: 500, body: {}.to_json)
      )
    end

    let(:timeout_response) do
      Vault::Responses::TreasuryPrime.new(
        OpenStruct.new(status: nil, body: {}.to_json)
      )
    end

    it 'expects the response as an argument' do
      expect { subject.handle_response }.to raise_error ArgumentError
    end

    it 'raises an error if the response is not good' do
      expect { subject.handle_response(bad_mock_response) }.to raise_error(
        Transfers::ProcessingError,
        'ACH could not be submitted - {:status=>500, :data=>#<OpenStruct>}'
      )
    end

    it 'raises a retry error if the response times out' do
      expect { subject.handle_response(timeout_response) }.to raise_error(
        Transfers::WillRetryProcessingError,
        'enqueue for retry'
      )
    end

    it 'updates the transfer status and id if its successful' do
      expect(xfer.status).to_not eq 'pending'
      expect(xfer.tp_id).to eq nil
      expect(xfer.processed_at).to eq nil
      subject.handle_response(good_mock_response)
      expect(xfer.reload.status).to eq 'pending'
      expect(xfer.tp_id).to eq 'good_treasury_id'
      expect(xfer.processed_at).to_not eq nil
    end
  end
end
