require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditTransaction do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let!(:new_cat) do
    create(:category, relationship_id: relationship.id, name: 'Bojangles')
  end
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:tx) { create(:tran, account: account) }
  let(:partner_tx) { create(:tran, account: account) }
  let(:disallowed_tx) { create(:tran) }

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(subject.resolve(id: tx.id)).to eq OpenStruct.new(
           transaction: nil,
           errors: [{ path: %w[attributes user], message: 'must be logged in' }]
         )
    end
  end

  context 'with a logged in user' do
    it 'returns an error if the user doesnt have access to the transaction' do
      expect(subject.resolve(id: disallowed_tx.id)).to eq OpenStruct.new(
           transaction: nil,
           errors: [{ path: %w[attributes id], message: 'does not exist' }]
         )
    end

    it 'returns an error if the transaction doesnt exist' do
      expect(subject.resolve(id: 12_345)).to eq OpenStruct.new(
           transaction: nil,
           errors: [{ path: %w[attributes id], message: 'does not exist' }]
         )
    end

    it 'doesnt return an error when editing a partner transaction' do
      expect(subject.resolve(id: partner_tx.id)).to eq OpenStruct.new(
           transaction: partner_tx, errors: []
         )
    end

    describe 'editing the transaction name' do
      it 'successfully updates the name when provided' do
        expect(tx.name).to_not eq 'new name'
        subject.resolve(id: tx.id, name: 'new name')
        expect(tx.reload.name).to eq 'new name'
      end

      it 'doesnt modify the name when nil is provided' do
        expected = tx.name
        subject.resolve(id: tx.id, name: nil)
        expect(tx.reload.name).to eq expected
      end

      it 'doesnt modify the name when empty string is provided' do
        expected = tx.name
        subject.resolve(id: tx.id, name: '')
        expect(tx.reload.name).to eq expected
      end
    end

    describe 'editing the category' do
      it 'successfully updates the category when provided' do
        expect(tx.category_name).to_not eq new_cat.name
        subject.resolve(id: tx.id, category_id: new_cat.id)
        expect(tx.reload.category).to eq new_cat
      end

      it 'doesnt modify the category when nil is provided' do
        expected = tx.category
        subject.resolve(id: tx.id, category_id: nil)
        expect(tx.reload.category).to eq expected
      end

      it 'doesnt modify the category when empty string is provided' do
        expected = tx.category
        subject.resolve(id: tx.id, category_id: '')
        expect(tx.reload.category).to eq expected
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        mutation editTransaction($input: EditTransactionInput!) {
          editTransaction(input: $input) {
            transaction {
              id
            account {
              id
            }
            amountInCents
            categoryName
            category {
              id
              name
              grouping
            }
            comments {
              id
            }
            displayDate
            description
            goal {
              id
            }
            name
            occurredAt
            ownership
            pending
            transfer {
              id
            }
            transferCompletionEstimate
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL
    end

    context 'transaction type' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              id: tx.id, name: 'integration name', category_id: new_cat.id
            }
          },
          context: { current_user: user }
        )
      end

      it 'should return the expected response' do
        expect(response.data['errors']).to eq nil
        t = OpenStruct.new(response.data['editTransaction']['transaction'])
        expect(t.id).to eq tx.id.to_s
        expect(t.account).to eq({ 'id' => account.id.to_s })
        expect(t.amountInCents).to eq tx.amount_in_cents
        expect(t.category).to eq(
          {
            'id' => new_cat.id.to_s,
            'name' => new_cat.name,
            'grouping' => new_cat.grouping
          }
        )
        expect(t.categoryName).to eq new_cat.name
        expect(t.comments).to eq []
        expect(t.displayDate).to eq tx.display_date&.iso8601
        expect(t.description).to eq tx.description
        expect(t.goal).to eq nil
        expect(t.name).to eq 'integration name'
        expect(t.occurredAt).to eq tx.occurred_at.to_date.iso8601
        expect(t.ownership).to eq tx.ownership
        expect(t.pending).to eq false
        expect(t.transfer).to eq nil
        expect(t.transferCompletionEstimate).to eq nil
      end
    end
  end
end
