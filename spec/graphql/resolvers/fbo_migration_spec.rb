require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::FboMigration do
  let!(:user) do
    create(
      :user,
      :with_account,
      account_bank_client: Vault::Client::TP_MISER_KEY
    )
  end
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:valid_status) { FboPendingMigration.statuses[:started] }

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an empty response' do
      expect(subject.resolve).to eq nil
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
        account: account,
        ssn_last_4: '4321',
        ssn_token: 'tkn_it5am3mar10'
      )
    end
    let!(:fbo_account) do
      create :account, bank_client: :fbo, owners: account.users
    end

    let(:mutation_string) { <<-GRAPHQL }
      query fboMigration {
        fboMigration {
          status
          fundsTransfer {
            transferTotal
          }
        }
      }
      GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            status: valid_status
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      fbo_migration = response.data['fboMigration']
      expect(fbo_migration).to be_present
      expect(fbo_migration['fundsTransfer']['transferTotal']).to eq 0
    end
  end
end
