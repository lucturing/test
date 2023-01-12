require 'rails_helper'

RSpec.describe Vault::Interfaces::Affirm::User do
  let(:user) { create :user, :with_profile }
  let(:mock_adapter) { instance_double 'Adapters::Affirm' }
  subject { described_class.new(client: mock_adapter) }

  describe '#get_status' do
    it 'makes the right API call' do
      expect(mock_adapter).to receive(:get).with(
        resource:
          "#{described_class::API_NAMESPACE}/module/#{user.universal_id}"
      )
      subject.get_status(user: user)
    end

    it 'returns the response' do
      allow(mock_adapter).to receive(:get).and_return('response')
      expect(subject.get_status(user: user)).to eq 'response'
    end
  end

  describe '#create' do
    it 'passes the correct data to the endpoint' do
      expect(mock_adapter).to receive(:post).with(
        resource: "#{described_class::API_NAMESPACE}/user",
        data: {
          partner_user_id: user.universal_id,
          phone_number: user.phone_number,
          first_name: user.first_name,
          last_name: user.last_name,
          email: user.email,
          address_line_1: user.profile.address.street_line_1,
          address_line_2: user.profile.address.street_line_2,
          zip_code: user.profile.address.postal_code,
          city: user.profile.address.city,
          state: user.profile.address.state
        }
      )
      subject.create(user: user)
    end

    it 'returns the response' do
      allow(mock_adapter).to receive(:post).and_return('response')
      expect(subject.create(user: user)).to eq 'response'
    end
  end
end
