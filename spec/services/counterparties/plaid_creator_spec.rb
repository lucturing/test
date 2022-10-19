require 'rails_helper'

RSpec.describe Counterparties::PlaidCreator do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:verification_status) { 'pending_automatic_verification' }
  let(:account_data) do
    {
      'id': 'lEPk9BWmqqhv5ePy1VMVSKrGVwXLZrHZeqlEr',
      'mask': '0000',
      'name': 'Plaid Checking',
      'subtype': 'checking',
      'type': 'depository',
      'verification_status': verification_status
    }
  end
  let(:params) do
    {
      'account': {
        'id': 'lEPk9BWmqqhv5ePy1VMVSKrGVwXLZrHZeqlEr',
        'mask': '0000',
        'name': 'Plaid Checking',
        'subtype': 'checking',
        'type': 'depository',
        'verification_status': 'pending_automatic_verification'
      },
      'account_id': 'lEPk9BWmqqhv5ePy1VMVSKrGVwXLZrHZeqlEr',
      'accounts': [account_data],
      'institution': {
        'institution_id': 'ins_109512',
        'name': 'Houndstooth Bank'
      },
      'link_session_id': '51c92284-259f-4880-a5b1-2632ad4fbd10',
      'public_token': 'public-sandbox-940bfab7-29bd-4ac6-9c94-d11e48e9ff40'
    }
  end

  let(:subject) { described_class.new(params: params, user: user) }
  let(:webhook_mock) { double('webhook API') }
  before do
    allow_any_instance_of(PlaidApi::Base).to receive(:webhook_api).and_return(
      webhook_mock
    )
    allow(webhook_mock).to receive(:update).and_return(
      { 'item' => { 'item_id' => '1234' } }
    )
    allow_any_instance_of(HiddenTemple::Counterparty).to receive(
      :upsert
    ).and_return true
  end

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

      subject.process
      expect(subject.handled?).to eq true
    end
  end

  describe '#process' do
    before do
      allow_any_instance_of(PlaidApi::TokenExchanger).to receive(
        :exchange_public_token
      ).and_return '1234'
      allow_any_instance_of(PlaidApi::Auth).to receive(
        :ach_data_for_counterparty
      ).and_return({})
    end

    it 'returns the created counterparties collection' do
      response = subject.process
      expect(response).to be_a Array
      expect(response.first).to be_a Counterparty
    end

    it 'updates existing counterparties and returns in the collection' do
      expect_any_instance_of(PlaidApi::Auth).to receive(
        :data_for
      ).and_return nil
      allow_any_instance_of(PlaidApi::TokenExchanger).to receive(
        :exchange_public_token
      ).and_return '1234'
      c = subject.create(account_data)
      update_params = params
      update_params[:accounts][0][:verification_status] = 'manually_verified'
      handler = described_class.new(params: update_params, user: user)
      expect(handler).to receive(:attempt_treasury_sync)
      expect { handler.process }.to_not change(Counterparty, :count)
      expect(handler.counterparties.first.id).to eq c.id
      expect(
        handler.counterparties.first.plaid_verification_status
      ).to eq 'manually_verified'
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

  describe '#update' do
    let(:account_data) do
      {
        'id': 'lEPk9BWmqqhv5ePy1VMVSKrGVwXLZrHZeqlEr',
        'mask': '0000',
        'name': 'Plaid Checking',
        'subtype': 'checking',
        'type': 'depository',
        'verification_status': 'pending_automatic_verification'
      }
    end
    let(:update_data) do
      {
        'id': 'lEPk9BWmqqhv5ePy1VMVSKrGVwXLZrHZeqlEr',
        'mask': '0000',
        'name': 'Plaid Checking',
        'subtype': 'checking',
        'type': 'depository',
        'verification_status': 'manually_verified'
      }
    end
    let(:counterparty) { subject.create(account_data) }

    before do
      allow_any_instance_of(PlaidApi::TokenExchanger).to receive(
        :exchange_public_token
      ).and_return '1234'
      counterparty
    end

    it 'returns nil and doesnt update any counteparties if the ids dont match' do
      expect_any_instance_of(Counterparty).to_not receive(:update)
      update_data['id'] = '1234'
      expect(update_data['id']).to_not eq counterparty.plaid_account_id
      expect(
        subject.update(existing: counterparty, data: update_data)
      ).to eq nil
    end

    it 'updates the plaid verification status of the existing object' do
      expect_any_instance_of(PlaidApi::Auth).to receive(
        :data_for
      ).and_return nil
      allow_any_instance_of(PlaidApi::Auth).to receive(
        :ach_data_for_counterparty
      ).and_return({})
      expect(
        counterparty.plaid_verification_status
      ).to_not eq 'manually_verified'
      expect(subject).to receive(:attempt_treasury_sync)
      subject.update(existing: counterparty, data: update_data)
      expect(counterparty.plaid_verification_status).to eq 'manually_verified'
    end

    it 'updates the plaid verification status for a data request regardless of the existing object
    ' do
      expect_any_instance_of(PlaidApi::Auth).to receive(:data_for).with(
        access_token: counterparty.plaid_access_token,
        account_id: counterparty.plaid_account_id
      ).and_return OpenStruct.new(verification_status: 'not-real-status')
      allow_any_instance_of(PlaidApi::Auth).to receive(
        :ach_data_for_counterparty
      ).and_return({})
      expect(counterparty.plaid_verification_status).to_not eq 'not-real-status'
      expect(subject).to receive(:attempt_treasury_sync)
      subject.update(existing: counterparty, data: update_data)
      expect(counterparty.plaid_verification_status).to eq 'not-real-status'
    end

    # it 'returns the counterparty' do
    #   expect_any_instance_of(PlaidApi::Auth).to receive(
    #     :data_for
    #   ).and_return nil
    #   c = subject.update(existing: counterparty, data: update_data)
    #   expect(c).to eq counterparty.reload
    # end
  end

  describe '#access_token' do
    it 'calls the TokenExchanger with expected arguments' do
      te = PlaidApi::TokenExchanger.new(keyset: 'zeta')
      expect(te).to receive(:exchange_public_token).with(
        public_token: 'public-sandbox-940bfab7-29bd-4ac6-9c94-d11e48e9ff40'
      ).and_return 'abc123'
      expect(PlaidApi::TokenExchanger).to receive(:new).and_return te
      expect(subject.access_token).to eq 'abc123'
    end

    it 'only calls the token exchanger once' do
      expect_any_instance_of(PlaidApi::TokenExchanger).to receive(
          :exchange_public_token
        )
        .exactly(1)
        .times.and_return '1234'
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
