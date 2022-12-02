require 'rails_helper'

RSpec.describe Vault::Interfaces::Alloy::OfacScreening do
  let(:pa) do
    create(
      :person_application,
      kyc_datum: create(:kyc_datum, alloy_full: { entity_token: 'bananas' })
    )
  end
  let(:mock_adapter) { instance_double 'Adapters::Alloy' }
  subject { described_class.new(client: mock_adapter) }

  describe '#enroll' do
    it 'passes the correct data to the endpoint' do
      expect(mock_adapter).to receive(:post).with(
        {
          resource: '/v1/evaluations',
          headers: {
            'alloy-entity-token' => 'bananas'
          },
          password: ENV['OFAC_WORKFLOW_SECRET'],
          username: ENV['OFAC_WORKFLOW_TOKEN'],
          data: {
            email_address: pa.user.email,
            name_first: pa.user.first_name,
            name_last: pa.user.last_name,
            address_line_1: pa.user.profile.street_address_1,
            address_line_2: pa.user.profile.street_address_2,
            address_city: pa.user.profile.city,
            address_state: pa.user.profile.state,
            address_postal_code: pa.user.profile.zipcode,
            document_ssn_last4: pa.user.profile.ssn_last_4,
            birth_date: pa.user.profile.date_of_birth,
            phone_number: pa.user.phone_number,
            address_country_code: 'US'
          }
        }
      )
      subject.enroll(person_application: pa)
    end

    it 'raises an error if the entity token is not present' do
      pa.kyc_datum.update(alloy_full: { entity_token: nil })
      expect { subject.enroll(person_application: pa) }.to raise_error(
        ArgumentError,
        "Cannot enroll PersonApplication #{pa.id} without an Alloy entity token"
      )
    end

    it 'returns the response' do
      allow(mock_adapter).to receive(:post).and_return('response')
      expect(subject.enroll(person_application: pa)).to eq 'response'
    end
  end
end
