require 'rails_helper'

RSpec.describe Vault::Interfaces::Treasury::Counterparty do
  let(:fake_client) { instance_double('Vault::Adapters::TreasuryPrimeApi') }
  subject { described_class.new(client: fake_client) }

  describe '#get' do
    it 'makes the expected request' do
      expect(fake_client).to receive(:get).with(resource: '/counterparty/1')
      subject.get(id: 1)
    end
  end

  describe '#create (payment_method: ach)' do
    it 'makes the expected request' do
      expect(fake_client).to receive(:post).with(
        resource: '/counterparty',
        data: {
          name_on_account: 'Mr. Bean',
          ach: {
            account_number: '123456789',
            routing_number: '987654321',
            account_type: 'checking i guess'
          }
        }
      )

      subject.create(
        payment_method: 'ach',
        account_number: '123456789',
        routing_number: '987654321',
        account_type: 'checking i guess',
        name_on_account: 'Mr. Bean'
      )
    end
  end

  describe '#create (payment_method: wire)' do
    let(:account_address) { build :address }
    let(:bank_address) { build :address }

    it 'makes the expected request' do
      expect(fake_client).to receive(:post).with(
        resource: '/counterparty',
        data: {
          name_on_account: 'Mr. Bean',
          wire: {
            account_number: '123456789',
            routing_number: '987654321',
            address_on_account: {
              street_line_1: account_address.street_line_1,
              street_line_2: account_address.street_line_2,
              city: account_address.city,
              state: account_address.state,
              postal_code: account_address.postal_code
            },
            bank_address: {
              street_line_1: bank_address.street_line_1,
              street_line_2: bank_address.street_line_2,
              city: bank_address.city,
              state: bank_address.state,
              postal_code: bank_address.postal_code
            },
            bank_name: 'First Bank of Markov'
          }
        }
      )

      subject.create(
        payment_method: 'wire',
        name_on_account: 'Mr. Bean',
        account_number: '123456789',
        routing_number: '987654321',
        account_address: account_address,
        bank_address: bank_address,
        bank_name: 'First Bank of Markov'
      )
    end
  end

  describe '#create (payment_method: unknown)' do
    it 'raises an error' do
      expect {
        subject.create(
          payment_method: 'soul',
          account_number: '123456789',
          routing_number: '987654321',
          name_on_account: 'Lucifer'
        )
      }.to raise_error(ArgumentError, "Don't know how to handle soul transfers")
    end
  end
end
