require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::PromoteIncomingAchDatum do
  let(:admin) { create(:admin) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:ach_datum) { create(:incoming_ach_datum) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(id: ach_datum.id)).to eq OpenStruct.new(
          paycheck_stream: nil,
          errors: [
            { path: %w[attributes admin], message: 'must be signed in' }
          ]
        )
      end
    end

    it 'returns no errors' do
      expect(subject.resolve(id: ach_datum.id)).to have_attributes(
        paycheck_stream: a_kind_of(PaycheckStream),
        errors: []
      )
    end

    context 'integration test' do
      let(:query_string) do
        <<~GQL
          mutation {
            adminPromoteIncomingAchDatum(input: { id: #{ach_datum.id} }) {
              paycheckStream {
                id
              }
              errors {
                path
                message
              }
            }
          }
        GQL
      end

      let(:response) do
        mutation(
          query_string,
          variables: { input: { id: ach_datum.id } },
          context: { current_admin: admin }
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminPromoteIncomingAchDatum']).to eq(
          'paycheckStream' => { 'id' => PaycheckStream.last.id.to_s },
          'errors' => []
        )
      end
    end
  end
end
