require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::IssueNewCard do
  let!(:account) { create(:account) }
  let!(:admin) { create(:admin) }
  let!(:user) { account.users.first }
  let!(:account2) { create(:account) }
  let!(:user2) { account2.users.first }
  let!(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:resolve) do
    subject.resolve(
      account_id: account.id,
      user_id: user.id,
      skip_notifications: true,
      override_active_check: true
    )
  end

  let(:issuance_recorder) do
    Cards::IssuanceRecorder.new(
      user: user,
      account: account,
      skip_notifications: true,
      override_active_check: true
    )
  end

  before do
    allow_any_instance_of(Account).to receive(:issue_cards).and_return true
    account.account_ownerships.update_all(tp_owner_id: 'abc123')
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(
          subject.resolve(account_id: account.id, user_id: user.id)
        ).to eq OpenStruct.new(
             card_records: nil,
             errors: [
               { path: %w[attributes admin], message: 'must be logged in' }
             ]
           )
      end
    end

    context 'with an authenticated admin' do
      it 'returns an error response if the account cannot be found' do
        expect(
          subject.resolve(account_id: nil, user_id: user.id)
        ).to eq OpenStruct.new(
             card_record: nil,
             errors: [
               { path: %w[attributes accountId], message: 'could not be found' }
             ]
           )
      end

      it 'returns an error response if the user cannot be found' do
        expect(
          subject.resolve(account_id: account.id, user_id: nil)
        ).to eq OpenStruct.new(
             card_record: nil,
             errors: [
               { path: %w[attributes userId], message: 'could not be found' }
             ]
           )
      end

      it 'calls the cards issuance recorder service' do
        expect(Cards::IssuanceRecorder).to receive(:new).with(
          account: account,
          user: user,
          skip_notifications: true,
          override_active_check: true
        ).and_return issuance_recorder

        subject.resolve(
          account_id: account.id,
          user_id: user.id,
          skip_notifications: true,
          override_active_check: true
        )
      end
    end
  end

  # describe 'integration' do
  #   let(:query_string) { <<-GRAPHQL }
  #       mutation adminIssueNewCard($input: IssueNewCardInput!) {
  #         adminIssueNewCard(input: $input) {
  #           cardRecord {
  #             id
  #             accountId
  #             createdAt
  #             processedAt
  #             cardId
  #             userId
  #           }
  #           errors {
  #             path
  #             message
  #           }
  #         }
  #       }
  #     GRAPHQL

  #   context 'success' do
  #     let(:response) do
  #       mutation(
  #         query_string,
  #         variables: {
  #           input: {
  #             account_id: account.id,
  #             user_id: user.id,
  #             override_active_check: true,
  #             skip_notifications: true
  #           }
  #         },
  #         context: {
  #           current_admin: admin
  #         }
  #       )
  #     end

  #     it 'should return the expected response' do
  #       binding.pry
  #       account.update(cards_issued_at: Date.current)
  #       expect(response.data['adminIssueNewCard']['errors']).to eq []
  #       # expect(response.data['adminIssueNewCard']['cardRecord']).to eq account
  #       #      .card_issue_records
  #     end
  #   end
  # end
end
