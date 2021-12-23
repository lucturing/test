require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::IssueCards do
  let!(:account) { create(:account) }
  let!(:admin) { create(:admin) }
  let!(:user) { account.users.first }
  let!(:account2) { create(:account) }
  let!(:user2) { account2.users.first }
  let!(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let!(:owner_id) { 'abc123' }

  before do
    allow_any_instance_of(Account).to receive(:issue_cards).and_return true
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(account_id: account.id)).to eq OpenStruct.new(
             card_records: nil,
             errors: [
               { path: %w[attributes admin], message: 'must be logged in' }
             ]
           )
      end
    end

    context 'with an authenticated admin' do
      it 'returns an error response if the account cannot be found' do
        expect(subject.resolve(account_id: nil)).to eq OpenStruct.new(
             card_records: nil,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'does not issue cards if card records already exist' do
        card_record =
          create(:card_issue_record, account_id: account2.id, user_id: user2.id)
        card_record.update(account_id: account2.id, user_id: user2.id)
        expect(subject.resolve(account_id: account2.id)).to eq OpenStruct.new(
             card_records: nil,
             errors: [
               { path: %w[attributes card], message: 'records already exist' }
             ]
           )
      end

      it 'issues cards with existing active cards if override is in params',
         { focus: true } do
        account.account_ownerships.update_all(tp_owner_id: 'abc123')
        card_record =
          create(
            :card_issue_record,
            account_id: account.id,
            user_id: user.id,
            created_at: 1.days.ago
          )
        card_record.update(account_id: account.id, user_id: user.id)
        response =
          subject.resolve(account_id: account.id, override_active_check: true)
        expect(response).to eq(
          OpenStruct.new(card_records: account.card_issue_records, errors: [])
        )
      end

      it 'with valid args creates a card issue record and returns it' do
        account.update(cards_issued_at: Date.current)
        response = subject.resolve(account_id: account.id)
        expect(response).to eq(
          OpenStruct.new(card_records: account.card_issue_records, errors: [])
        )
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminIssueCards($input: IssueCardsInput!) {
          adminIssueCards(input: $input) {
            cardRecords {
              id
              accountId
              createdAt
              processedAt
              userId
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    context 'success' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              account_id: account.id
            }
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        account.update(cards_issued_at: Date.current)
        expect(response.data['adminIssueCards']['errors']).to eq []
        expect(response.data['adminIssueCards']['cardRecords']).to eq account
             .card_issue_records
      end
    end
  end
end
