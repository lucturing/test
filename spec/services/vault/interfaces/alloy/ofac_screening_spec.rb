require 'rails_helper'

RSpec.describe Vault::Interfaces::Alloy::OfacScreening do
  let(:pa_id) { '123-person-id' }
  let(:mock_adapter) { instance_double 'Adapters::Alloy' }
  subject { described_class.new(client: mock_adapter) }

  describe '#enroll' do
    it 'passes the correct data to the endpoint' do
      expect(mock_adapter).to receive(:post).with(
        {
          resource: '/v1/evaluations',
          headers: {
            'alloy-external-entity-id' => '123-person-id'
          },
          password: ENV['OFAC_WORKFLOW_SECRET'],
          username: ENV['OFAC_WORKFLOW_TOKEN']
        }
      )
      subject.enroll(person_application_id: pa_id)
    end

    it 'returns the response' do
      allow(mock_adapter).to receive(:post).and_return('response')
      expect(subject.enroll(person_application_id: pa_id)).to eq 'response'
    end
  end
end
