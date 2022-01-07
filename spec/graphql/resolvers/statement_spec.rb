require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Statement do
  let(:account) { create(:account) }
  let(:account_without_statements) { create(:account) }
  let!(:user) { account.users.first }
  let!(:statement) { create(:statement, account: account) }
  let!(:not_my_statement) { create(:statement) }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(statement_id: 1234)
        ).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'returns the corresponding statement' do
        expect(subject.resolve(statement_id: statement.id)).to eq statement
      end

      it 'returns nil if the statement doesnt match the current users account' do
        expect(subject.resolve(statement_id: not_my_statement.id)).to eq nil
      end

      it 'returns nil if the current users account doesnt have statements' do
        expect(
          described_class
            .new(
              object: nil,
              context: {
                current_user: account_without_statements.users.first
              },
              field: nil
            )
            .resolve(statement_id: statement.id)
        ).to eq nil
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

    context 'statement type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        expect_any_instance_of(Statement).to receive(
          :display_url
        ).and_return 'url'
        s = OpenStruct.new(response.data['statements'][0])
        expect(s.id).to eq statement.id.to_s
        expect(s.url).to eq 'url'
        expect(s.date).to eq statement.date.strftime('%Y-%m-%d')
      end
    end
  end
end
