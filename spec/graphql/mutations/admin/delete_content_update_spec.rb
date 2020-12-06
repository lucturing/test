require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::DeleteContentUpdate do
  let!(:admin) { create(:admin) }
  let(:cu) do
    create(:content_update, creator: admin, title: 'do not', body: 'match')
  end
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  context 'admin is not signed in' do
    let(:ctx) { { current_admin: nil } }

    it 'returns an error response' do
      expect(subject.resolve(id: cu.id)).to eq OpenStruct.new(
           ok: false,
           errors: [
             { path: %w[attributes admin], message: 'must be signed in' }
           ]
         )
    end
  end

  context 'for a missing content update' do
    it 'returns an error response' do
      expect(subject.resolve(id: 1234)).to eq OpenStruct.new(
           ok: false,
           errors: [{ path: %w[attributes id], message: 'could not be found' }]
         )
    end
  end

  context 'with valid arguments' do
    it 'deletes the update' do
      expect(cu.persisted?).to eq true
      subject.resolve(id: cu.id)
      expect(ContentUpdate.find_by(id: cu.id)).to eq nil
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        mutation adminDeleteContentUpdate($input: DeleteContentUpdateInput!) {
          adminDeleteContentUpdate(input: $input) {
            ok
            errors {
              path
              message
            }
          }
        }
      GRAPHQL
    end

    context 'adminContentUpdate type' do
      let(:response) do
        mutation(
          query_string,
          variables: { input: { id: cu.id } }, context: { current_admin: admin }
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminDeleteContentUpdate']['errors']).to eq []
        expect(response.data['adminDeleteContentUpdate']['ok']).to eq true
      end
    end
  end
end
