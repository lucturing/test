require 'rails_helper'

RSpec.describe Counterparties::ManualCreator do
  let!(:user) { create :user, :with_account }
  let(:fake_client) { instance_double('Vault::Adapters::TreasuryPrimeApi') }
  let(:counterparty_api) do
    Vault::Interfaces::Treasury::Counterparty.new(client: fake_client)
  end

  subject { described_class.new(params: params, user: user) }

  before do
    allow_any_instance_of(Account).to receive_message_chain(
      :vault_client,
      :counterparty_api
    ) { counterparty_api }
  end

  context 'ach transfer' do
    let(:params) do
      {
        payment_method: 'ach',
        account_number: '123456789',
        routing_number: '987654321',
        name: 'Cool Beans Beanbag Co.',
        context: 'transfer',
        account_type: 'checking'
      }
    end

    before do
      allow(counterparty_api).to receive(:create_ach)
        .with(
          name_on_account: 'Cool Beans Beanbag Co.',
          account_number: '123456789',
          routing_number: '987654321',
          account_type: 'checking'
        )
        .and_return(
          Vault::Responses::TreasuryPrime.new(
            OpenStruct.new(
              { status: 200, body: { id: SecureRandom.hex }.to_json }
            )
          )
        )
    end

    it 'is successful', :aggregate_failures do
      expect(counterparty_api).to receive(:create_ach).once
      expect(subject.process).to be true
      expect(subject.errors).to be_blank
    end

    context 'with multiple accounts on the same client' do
      let!(:fbo_account_1) do
        create :account, :fbo, owners: [user, create(:user)]
      end
      let!(:fbo_account_2) do
        create :account, :fbo, owners: [user, create(:user)]
      end

      it 'is successful', :aggregate_failures do
        expect(counterparty_api).to receive(:create_ach).twice
        expect(subject.process).to be true
        expect(subject.errors).to be_blank
      end
    end
  end

  context 'wire transfer' do
    let(:bank_address) do
      build :address,
            street_line_1: '1 Finance St',
            street_line_2: nil,
            city: 'Bankersville',
            state: 'CA',
            postal_code: '90210'
    end
    let(:account_address) do
      build :address,
            street_line_1: '123 Jellybean Lane',
            street_line_2: 'Ste 45',
            city: 'Bagton',
            state: 'MA',
            postal_code: '54321'
    end

    let(:params) do
      {
        payment_method: 'wire',
        account_number: '123456789',
        routing_number: '987654321',
        name: 'Cool Beans Beanbag Co.',
        context: 'transfer',
        account_type: 'checking',
        bank_address: {
          street_line_1: bank_address.street_line_1,
          street_line_2: nil,
          city: bank_address.city,
          state: bank_address.state,
          postal_code: bank_address.postal_code
        },
        account_address: {
          street_line_1: account_address.street_line_1,
          street_line_2: account_address.street_line_2,
          city: account_address.city,
          state: account_address.state,
          postal_code: account_address.postal_code
        },
        bank_name: 'Capital Two'
      }
    end

    before do
      expect(counterparty_api).to receive(:create_wire)
        .with(
          name_on_account: 'Cool Beans Beanbag Co.',
          account_number: '123456789',
          routing_number: '987654321',
          account_address: account_address,
          bank_address: bank_address,
          bank_name: 'Capital Two'
        )
        .and_return(
          Vault::Responses::TreasuryPrime.new(
            OpenStruct.new(
              { status: 200, body: { id: SecureRandom.hex }.to_json }
            )
          )
        )
    end

    it 'is successful', :aggregate_failures do
      expect(subject.process).to be true
      expect(subject.errors).to be_blank
    end
  end

  context 'internal ACH transfer' do
    let(:params) do
      {
        account_id: user.main_account.id,
        payment_method: 'ach',
        account_number: '123456789',
        routing_number: '987654321',
        name: 'Annas Account',
        context: 'internal',
        account_type: 'checking'
      }
    end

    before do
      allow(counterparty_api).to receive(:create_ach)
        .with(
          name_on_account: 'Annas Account',
          account_number: '123456789',
          routing_number: '987654321',
          account_type: 'checking'
        )
        .and_return(
          Vault::Responses::TreasuryPrime.new(
            OpenStruct.new(
              {
                status: 200,
                body: { id: 'a-trez-prime-countahpardee-id' }.to_json
              }
            )
          )
        )
    end

    it 'is successful', :aggregate_failures do
      expect(counterparty_api).to receive(:create_ach).once
      expect(subject.process).to be true
      expect(subject.errors).to be_blank
      expect(user.main_account.internal_counterparty).to have_attributes(
        name: 'Annas Account',
        payment_method: 'ach',
        context: 'internal',
        mask: '6789',
        external_keys:
          a_collection_containing_exactly(
            an_object_having_attributes(token: 'a-trez-prime-countahpardee-id')
          )
      )
    end

    context 'with multiple accounts on the same client' do
      let!(:fbo_account_1) do
        create :account, :fbo, owners: [user, create(:user)]
      end
      let!(:fbo_account_2) do
        create :account, :fbo, owners: [user, create(:user)]
      end

      it 'is successful', :aggregate_failures do
        expect(counterparty_api).to receive(:create_ach).twice
        expect(subject.process).to be true
        expect(subject.errors).to be_blank
      end
    end
  end
end
