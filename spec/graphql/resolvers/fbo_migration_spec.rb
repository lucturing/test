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

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an empty response' do
      expect(subject.resolve).to eq nil
    end
  end

  describe '#resolve' do
    context 'with a logged in user' do
      it 'returns an empty response' do
        expect(subject.resolve).to eq nil
      end
    end
  end

  describe 'integration' do
    let(:account) { user.accounts.first }

    let(:query_string) { <<-GRAPHQL }
      query fboMigration {
        fboMigration {
          status
          fundsTransfer {
            transferTotal
          }
        }
      }
      GRAPHQL

    let(:response) { query(query_string, context: ctx) }

    it 'should return the expected response' do
      fbo_migration = response.data['fboMigration']
      expect(fbo_migration).to be_nil
    end
  end
end
