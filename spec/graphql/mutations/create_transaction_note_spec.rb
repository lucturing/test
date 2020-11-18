require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateTransactionNote do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:tx) { create(:tran, account: account) }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:resolve) { subject.resolve(transaction_id: tx.id, body: 'hi there') }
  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(resolve).to eq OpenStruct.new(
           transaction: nil,
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end
  end

  context 'with valid arguments' do
    it 'creates the note' do
      expect { resolve }.to change(Note, :count).by(1)
      expect(tx.reload.notes.last.body).to eq 'hi there'
    end

    it 'returns the transaction' do
      response = resolve
      expect(response[:transaction]).to eq tx.reload
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        mutation createTransactionNote($input: CreateTransactionNoteInput!) {
          createTransactionNote(input: $input) {
            transaction {
              id
              notes {
                id
                body
              }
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
        query_string,
        variables: { input: { transaction_id: tx.id, body: 'hi there' } },
        context: { current_user: user }
      )
    end

    it 'should return the expected response' do
      t = OpenStruct.new(response.data['createTransactionNote']['transaction'])
      expect(t.id).to eq tx.id.to_s
      expect(t.notes.empty?).to eq false
      expect(t.notes.last['body']).to eq 'hi there'
    end
  end
end
