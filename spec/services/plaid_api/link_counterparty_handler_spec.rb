require 'rails_helper'

RSpec.describe PlaidApi::LinkCounterpartyHandler do
  let(:user) { create(:user) }
  let(:account_data) do
    {
      "id": 'lEPk9BWmqqhv5ePy1VMVSKrGVwXLZrHZeqlEr',
      "mask": '0000',
      "name": 'Plaid Checking',
      "subtype": 'checking',
      "type": 'depository',
      "verification_status": 'pending_automatic_verification'
    }
  end
  let(:params) do
    {
      "account": {
        "id": 'lEPk9BWmqqhv5ePy1VMVSKrGVwXLZrHZeqlEr',
        "mask": '0000',
        "name": 'Plaid Checking',
        "subtype": 'checking',
        "type": 'depository',
        "verification_status": 'pending_automatic_verification'
      },
      "account_id": 'lEPk9BWmqqhv5ePy1VMVSKrGVwXLZrHZeqlEr',
      "accounts": [account_data],
      "institution": {
        "institution_id": 'ins_109512', "name": 'Houndstooth Bank'
      },
      "link_session_id": '51c92284-259f-4880-a5b1-2632ad4fbd10',
      "public_token": 'public-sandbox-940bfab7-29bd-4ac6-9c94-d11e48e9ff40'
    }
  end

  let(:subject) { described_class.new(params: params, user: user) }

  describe '#initialize' do
    it 'expects arguments for params and user' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(user: user) }.to raise_error ArgumentError
      expect { described_class.new(user: user, params: {}) }.to_not raise_error
    end

    it 'raises an error if the user is nil' do
      expect {
        described_class.new(user: nil, params: {})
      }.to raise_error Exception
    end
  end

  describe '#handled?' do
    it 'returns false if there have been no generated counterparties' do
      expect(subject.handled?).to eq false
    end

    it 'returns true if there have been counterparties created' do
      allow_any_instance_of(PlaidApi::TokenExchanger).to receive(
        :exchange_public_token
      ).and_return '1234'
      allow(subject.webhook_api).to receive(:update).and_return(
        { 'item' => { 'item_id' => '1234' } }
      )
      subject.process
      expect(subject.handled?).to eq true
    end
  end

  describe '#process' do
    before do
      allow_any_instance_of(PlaidApi::TokenExchanger).to receive(
        :exchange_public_token
      ).and_return '1234'
      allow(subject.webhook_api).to receive(:update).and_return(
        { 'item' => { 'item_id' => '1234' } }
      )
    end

    it 'returns the created counterparties collection' do
      response = subject.process
      expect(response).to be_a Array
      expect(response.first).to be_a Counterparty
    end

    it 'ensures the user adding the counterparty can access it' do
      expect(user.counterparties).to be_empty
      expect { subject.process }.to change(AccessibleCounterparty, :count).by(1)
      expect(user.counterparties).to_not be_empty
    end

    it 'enrolls the counterparty in webhooks' do
      subject.process
      expect(subject.counterparties.first.plaid_webhook_id).to eq '1234'
    end
  end

  describe '#create' do
    it 'expects an argument' do
      expect { subject.create }.to raise_error ArgumentError
    end

    it 'creates a counterparty from the expected data' do
      allow_any_instance_of(PlaidApi::TokenExchanger).to receive(
        :exchange_public_token
      ).and_return '1234'
      c = subject.create(account_data)
      expect(c.name).to eq 'Plaid Checking'
      expect(c.persisted?).to eq true
      expect(c.account_type).to eq 'checking'
      expect(c.mask).to eq '0000'
      expect(c.creator).to eq user
      expect(c.plaid_institution_name).to eq 'Houndstooth Bank'
      expect(c.plaid_institution_id).to eq 'ins_109512'
      expect(c.plaid_verification_status).to eq 'pending_automatic_verification'
      expect(c.plaid_public_token).to eq nil
      expect(c.plaid_access_token).to eq '1234'
      expect(c.plaid_account_id).to eq 'lEPk9BWmqqhv5ePy1VMVSKrGVwXLZrHZeqlEr'
    end

    it 'records the public token if the access token isnt exchanged' do
      allow_any_instance_of(PlaidApi::TokenExchanger).to receive(
        :exchange_public_token
      ).and_return nil
      c = subject.create(account_data)
      expect(c.plaid_access_token).to eq nil
      expect(
        c.plaid_public_token
      ).to eq 'public-sandbox-940bfab7-29bd-4ac6-9c94-d11e48e9ff40'
    end
  end

  describe '#access_token' do
    it 'calls the TokenExchanger with expected arguments' do
      te = PlaidApi::TokenExchanger.new
      expect(te).to receive(:exchange_public_token).with(
        public_token: 'public-sandbox-940bfab7-29bd-4ac6-9c94-d11e48e9ff40'
      ).and_return 'abc123'
      expect(PlaidApi::TokenExchanger).to receive(:new).and_return te
      expect(subject.access_token).to eq 'abc123'
    end

    it 'only calls the token exchanger once' do
      expect_any_instance_of(PlaidApi::TokenExchanger).to receive(
        :exchange_public_token
      ).exactly(1).times.and_return '1234'
      expect(subject.access_token).to eq '1234'
      expect(subject.access_token).to eq '1234'
    end

    it 'safely handles invalid request errors' do
      expect_any_instance_of(PlaidApi::TokenExchanger).to receive(
        :exchange_public_token
      ).and_raise Plaid::InvalidRequestError.new(nil, nil, nil, nil, nil)
      expect(subject.access_token).to eq nil
    end
  end
end
