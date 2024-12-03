require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::DeletePaycheckStream do
  let!(:user) { create(:user, :with_account) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let!(:stream) do
    create(:paycheck_stream,
           company_name: 'Hooah',
           account: user.accounts.first)
  end

  describe '#resolve' do
    it 'returns an error response if the user isnt signed in' do
      response =
        described_class
        .new(object: nil, field: nil, context: {})
        .resolve(id: stream.id)
      expect(response.ok).to eq false
      expect(response.errors).to eq [
        { path: %w[attributes user], message: 'must be signed in' }
      ]
    end

    it 'returns an error response if the id cant be found' do
      expect(subject.resolve(id: 1234).errors).to eq [
        { path: %w[attributes id], message: 'could not be found' }
      ]
    end
    context 'if the stream isnt accessible to the current user' do
      let!(:stream) do
        create(:paycheck_stream, company_name: 'Hooah')
      end

      it 'returns an error response' do
        expect(subject.resolve(id: stream.id).errors).to eq [
          { path: %w[attributes id], message: 'could not be found' }
        ]
      end
    end

    it 'archives the stream' do
      expect { subject.resolve(id: stream.id) }.to(
        change do
          stream.reload.archived_at
        end
       .from(nil)
      )
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation deletePaycheckStream($input: DeletePaycheckStreamInput!) {
        deletePaycheckStream(input: $input) {
          ok
        }
      }
    GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            id: stream.id
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      puts response.inspect if response.errors.present?
      status = response.data.dig('deletePaycheckStream', 'ok')
      expect(status).to eq true
    end
  end
end
