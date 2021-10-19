require 'rails_helper'

RSpec.describe Vault::Interfaces::Treasury::Person do
  let(:fake_client) { instance_double('Vault::Adapters::TreasuryPrimeApi') }
  subject { described_class.new(client: fake_client) }

  describe '#get' do
    it 'makes the expected request' do
      expect(fake_client).to receive(:get).with(resource: '/person/1')
      subject.get(id: 1)
    end
  end

  describe '#update' do
    context 'address' do
      let!(:params) do
        {
          physical_address: Address::Domestic.new.to_hash,
          mailing_address:
            Address::Domestic.new(
              street_line_1: '123 Main St',
              street_line_2: nil,
              city: 'Boston',
              state: 'MA',
              postal_code: '54321'
            ).to_hash
        }
      end

      it 'makes the expected request' do
        expect(fake_client).to receive(:patch).with(
          resource: '/person/2',
          data: {
            mailing_address: {
              city: 'Boston',
              postal_code: '54321',
              state: 'MA',
              street_line_1: '123 Main St'
            }
          }
        )

        subject.update(id: 2, params: params)
      end
    end

    context 'email & phone' do
      let!(:params) do
        { email: 'email@email.email', phone_number: '234567890' }
      end

      it 'makes the expected request' do
        expect(fake_client).to receive(:patch).with(
          resource: '/person/2',
          data: {
            email: 'email@email.email',
            phone_number: '234567890'
          }
        )

        subject.update(id: 2, params: params)
      end
    end
  end
end
