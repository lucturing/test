require 'rails_helper'

RSpec.describe Vault::Interfaces::Treasury::Check do
  let(:fake_client) { instance_double('Vault::Adapters::TreasuryPrimeApi') }
  subject { described_class.new(client: fake_client) }

  describe 'get' do
    it 'makes the expected request' do
      expect(fake_client).to receive(:get).with(resource: '/check/1')

      subject.get(id: 1)
    end
  end

  describe 'create' do
    it 'makes the expected request' do
      expect(fake_client).to receive(:post).with(
        resource: '/check',
        idempotency_key: '123abc',
        data: {
          account_id: 'account_tp_id',
          amount: '10.00',
          memo: 'July rent',
          message: 'This is for rent for the house we live in',
          recipient: {
            name: 'Bob the Builder',
            address: {
              street_line_1: '123 Main St',
              street_line_2: nil,
              city: 'Boston',
              state: 'MA',
              postal_code: '54321'
            }
          }
        }
      )
      subject.create(
        params: {
          account_id: 'account_tp_id',
          amount: '10.00',
          memo: 'July rent',
          message: 'This is for rent for the house we live in',
          recipient: {
            name: 'Bob the Builder',
            address:
              Address::Domestic.new(
                street_line_1: '123 Main St',
                street_line_2: nil,
                city: 'Boston',
                state: 'MA',
                postal_code: '54321'
              ).to_hash
          }
        },
        idempotency_key: '123abc'
      )
    end
  end

  # TODO: Implement once TP supports check stopping
  # describe 'update' do
  #   it 'makes the expected request' do
  #     expect(fake_client).to receive(:patch).with(
  #       resource: '/wire/1',
  #       data: {
  #         status: 'canceled'
  #       }
  #     )
  #     subject.cancel(id: 1)
  #   end
  # end
end
