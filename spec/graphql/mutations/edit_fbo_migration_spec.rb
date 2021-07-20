require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditFboMigration do
  let!(:user) { create(:user, :with_account) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:valid_status) { FboPendingMigration.statuses[:started] }

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(status: 'anything')).to eq OpenStruct.new(
           fbo_migration: nil,
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end
  end

  describe '#resolve' do
    context 'with a logged in user' do
    end
  end

  describe 'integration' do
    let(:account) { user.accounts.first }
    let!(:fbo_migration) do
      user.create_fbo_pending_migration(
        account: account, ssn_last_4: '4321', ssn_token: 'tkn_it5am3mar10'
      )
    end
    let!(:fbo_account) do
      create :account, bank_client: :fbo, owners: account.users
    end

    let(:mutation_string) do
      <<-GRAPHQL
      mutation editFboMigration($input: EditFboMigrationInput!) {
        editFboMigration(input: $input) {
          fboMigration {
            status
          }
          errors {
            path
            message
          }
        }
      }
      GRAPHQL
    end

    let(:response) do
      mutation(
        mutation_string,
        variables: { input: { status: valid_status } }, context: ctx
      )
    end

    it 'should return the expected response' do
      puts response.inspect
      fbo_migration = response.data.dig('editFboMigration', 'fboMigration')
      errors = response.data.dig('editFboMigration', 'errors')
      expect(errors).to_not be_present
      expect(fbo_migration).to be_present
    end
  end
end
