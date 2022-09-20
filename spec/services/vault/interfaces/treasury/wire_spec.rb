require 'rails_helper'

RSpec.describe Vault::Interfaces::Treasury::Wire do
  let(:fake_client) { instance_double('Vault::Adapters::TreasuryPrimeApi') }
  subject { described_class.new(client: fake_client) }

  describe 'get' do
    it 'makes the expected request' do
      expect(fake_client).to receive(:get).with(resource: '/wire/1')

      subject.get(id: 1)
    end
  end

  describe 'all' do
    it 'makes the expected request' do
      expect(fake_client).to receive(:get).with(resource: '/wire')

      subject.all
    end

    it 'makes the expected request when filtered' do
      expect(fake_client).to receive(:get).with(
        resource: '/wire?counterparty_id=abc123&status=pending'
      )

      subject.all(status: 'pending', counterparty_id: 'abc123')
    end
  end

  describe 'create' do
    let(:instructions) do
      '200 Characters: Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco l'
    end

    it 'makes the expected request' do
      expect(fake_client).to receive(:post).with(
        resource: '/wire',
        data: {
          account_id: 'account_tp_id',
          counterparty_id: 'counterparty_tp_id',
          amount: '399.99',
          idempotency_key: '123abc',
          instructions: instructions.first(140)
        }
      )
      subject.create(
        account_id: 'account_tp_id',
        counterparty_id: 'counterparty_tp_id',
        amount_in_cents: 39_999,
        idempotency_key: '123abc',
        instructions: instructions
      )
    end
  end

  describe 'cancel' do
    it 'makes the expected request' do
      expect(fake_client).to receive(:patch).with(
        resource: '/wire/1',
        data: {
          status: 'canceled'
        }
      )
      subject.cancel(id: 1)
    end
  end
end
