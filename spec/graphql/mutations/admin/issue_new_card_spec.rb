require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::IssueNewCard, :include_vault_client do
  let!(:account) { create(:account) }
  let!(:admin) { create(:admin) }
  let!(:user) { account.users.first }
  let!(:account2) { create(:account) }
  let!(:user2) { account2.users.first }
  let!(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let!(:phys_card_product) { create(:card_product, modality: 'physical') }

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
      override_active_check: true,
      skip_auto_enqueue: true,
      card_product: phys_card_product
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

      it 'creates a new card issue record' do
        expect(Cards::IssuanceRecorder).to receive(:new).with(
          account: account,
          user: user,
          skip_notifications: true,
          override_active_check: true,
          skip_auto_enqueue: true,
          card_product: phys_card_product
        ).and_return issuance_recorder

        expect { resolve }.to change(CardIssueRecord, :count).by(1)
      end

      it 'issues a new card when theres a current active card' do
        existing_card =
          create(
            :card,
            account: account,
            user: user,
            status: 'active',
            tp_id: 'tp1234',
            bank_client: 'fbo',
            card_product: phys_card_product
          )

        expect { resolve }.to change(CardIssueRecord, :count).by(1)
        expect(user.card_issue_records.last.card_id).to_not eq nil
        expect(user.cards.last.tp_id).to_not eq nil
        expect(user.cards.last).to_not eq existing_card
      end

      it 'does not cancel the existing card' do
        existing_card =
          create(
            :card,
            account: account,
            user: user,
            status: 'active',
            tp_id: 'tp1234',
            bank_client: 'fbo',
            card_product: phys_card_product
          )

        resolve
        expect(existing_card.status).to eq 'active'
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminIssueNewCard($input: IssueNewCardInput!) {
          adminIssueNewCard(input: $input) {
            cardRecord {
              id
              accountId
              cardId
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
              account_id: account.id,
              user_id: user.id,
              override_active_check: true,
              skip_notifications: true
            }
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminIssueNewCard']['errors']).to eq []
        expect(response.data['adminIssueNewCard']['cardRecord']).to eq(
          {
            'accountId' => account.id.to_s,
            'id' => user.card_issue_records.last.id.to_s,
            'userId' => user.id.to_s,
            'cardId' => user.cards.last.id.to_s
          }
        )
      end
    end
  end
end
