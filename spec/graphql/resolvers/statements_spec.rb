require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Statements do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:statement) { create(:statement, account: account) }
  let!(:tax_statement) do
    create(:statement, account: account, scope: 'tax_document')
  end
  let!(:not_my_statement) { create(:statement) }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq Statement.none
      end
    end

    context 'with an authenticated user' do
      it 'returns statements a user has access to' do
        expect(subject.resolve.to_a).to eq [statement, tax_statement]
      end
    end

    context 'with a scope' do
      it 'returns monthly statements when given monthly scope' do
        expect(subject.resolve(scope: 'monthly').to_a).to eq [statement]
      end

      it 'returns tax documents when given tax scope' do
        expect(subject.resolve(scope: 'tax').to_a).to eq [tax_statement]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query statements {
          statements {
            id
            url
            date
            scope
          }
        }
      GRAPHQL

    let(:response) { query(query_string, variables: {}, context: context) }

    it 'should return the expected response' do
      allow_any_instance_of(Statement).to receive(:display_url).and_return 'url'
      s = OpenStruct.new(response.data['statements'][0])
      expect(s.id).to eq statement.id.to_s
      expect(s.url).to eq 'url'
      expect(s.date).to eq statement.date.strftime('%Y-%m-%d')
      expect(s.scope).to eq statement.scope
    end
  end
end
