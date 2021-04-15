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

    describe 'engaging with a bill payment' do
      let(:bill) do
        create(
          :bill,
          bill_counterparty:
            create(:bill_counterparty, creator: user, account: account),
          frequency: 'monthly',
          day_one: 1,
          creator: user,
          account: account,
          starts_on: 1.month.ago
        )
      end
      let(:bp) { bill.bill_payments.first }

      it 'raises an error if the provided id isnt a bill the account has access to' do
        expect(
          subject.resolve(id: tx.id, bill_payment_id: '123')
        ).to eq OpenStruct.new(
             transaction: tx,
             errors: [
               {
                 path: %w[attributes billPaymentId],
                 message: 'could not be found'
               }
             ]
           )
      end

      it 'associates the tx to the bill payment' do
        expect(bp.transaction_appeared_at).to eq nil
        r = subject.resolve(id: tx.id, bill_payment_id: bp.id)
        expect(r.transaction.id).to eq tx.id
        expect(r.errors).to eq []
        expect(r.transaction.bill_payment_id).to eq bp.id
        expect(bp.reload.transaction_appeared_at).to_not eq nil
      end

      it 'raises an error if the bill payment is already associated to a transaction' do
        tx2 = create(:tran, account: account, bill_payment_id: bp.id)
        bp.update(transaction_appeared_at: 1.day.ago)
        r = subject.resolve(id: tx.id, bill_payment_id: bp.id)
        expect(r.transaction.id).to eq tx.id
        expect(r.errors).to eq [
             {
               path: %w[attributes billPaymentId],
               message: 'is already associated with a transaction'
             }
           ]
        expect(r.transaction.bill_payment_id).to eq nil
      end

      it 'raises an error if the bill payment is an actually paid bill that isnt associated' do
        bp.update(tp_id: 'bp_123')
        r = subject.resolve(id: tx.id, bill_payment_id: bp.id)
        expect(r.transaction.id).to eq tx.id
        expect(r.errors).to eq [
             {
               path: %w[attributes billPaymentId],
               message: 'was directly paid and cannot be associated manually'
             }
           ]
        expect(r.transaction.bill_payment_id).to eq nil
      end

      it 'disassociates the bill payment if specified' do
        tx.update(bill_payment_id: bp.id)
        bp.update(transaction_appeared_at: 1.day.ago)
        r =
          subject.resolve(
            id: tx.id, bill_payment_id: nil, clear_bill_payment: true
          )
        expect(r.transaction.id).to eq tx.id
        expect(r.errors).to eq []
        expect(r.transaction.bill_payment_id).to eq nil
        expect(bp.reload.transaction_appeared_at).to eq nil
      end

      it 'doesnt disassociate a bill payment thats an actual payment transaction' do
        tx.update(bill_payment_id: bp.id)
        bp.update(transaction_appeared_at: 1.day.ago, tp_id: 'bp_123')
        r =
          subject.resolve(
            id: tx.id, bill_payment_id: nil, clear_bill_payment: true
          )
        expect(r.transaction.id).to eq tx.id
        expect(r.errors).to eq [
             {
               path: %w[attributes billPaymentId],
               message:
                 'cannot be unassociated from a directly paid bill payment'
             }
           ]
        expect(r.transaction.bill_payment_id).to eq bp.id
        expect(bp.reload.transaction_appeared_at).to_not eq nil
      end
    end

    describe 'engaging with a goal' do
      let(:goal) do
        create(:goal, users: account.users, creator: user).tap do |g|
          g.goal_ledger_items.create!(
            source: account,
            credit_amount_in_cents: 10_000,
            ending_balance_in_cents: 10_000
          )
        end
      end
      before { tx.update(amount_in_cents: -500) }

      it 'runs the goal adjuster apply if associating to a valid goal' do
        ga = Transactions::GoalAdjuster.new(tx: tx, goal: goal)
        expect(ga).to receive(:apply).and_call_original
        expect(Transactions::GoalAdjuster).to receive(:new).with(
          tx: tx, goal: goal
        ).and_return ga
        r = subject.resolve(id: tx.id, goal_id: goal.id)
        expect(r.transaction.goal_id).to eq goal.id
      end

      it 'returns an error if the goal doesnt belong to the users the account is associated with' do
        goal.update(users: create_list(:user, 2))
        expect(Transactions::GoalAdjuster).to_not receive(:new)
        r = subject.resolve(id: tx.id, goal_id: goal.id)
        expect(r.transaction.id).to eq tx.id
        expect(r.errors).to eq [
             {
               path: %w[attributes goalId],
               message: 'That goal could not be found'
             }
           ]
      end

      it 'returns an error if the transaction is a credit' do
        tx.update(amount_in_cents: 500)
        expect(Transactions::GoalAdjuster).to_not receive(:new)
        r = subject.resolve(id: tx.id, goal_id: goal.id)
        expect(r.transaction.id).to eq tx.id
        expect(r.errors).to eq [
             {
               path: %w[attributes id],
               message:
                 "Credit transactions can't be applied to a goal. Please transfer funds instead."
             }
           ]
      end

      it 'unassociates a transaction with a goal' do
        tx.update(goal_id: goal.id)
        ga = Transactions::GoalAdjuster.new(tx: tx, goal: goal)
        expect(ga).to receive(:revert).and_call_original
        expect(Transactions::GoalAdjuster).to receive(:new).with(
          tx: tx, goal: goal
        ).and_return ga
        r = subject.resolve(id: tx.id, clear_goal: true)
        expect(r.transaction.goal_id).to eq nil
      end

      it 'doesnt unassociate a transaction from a goal thats from a transfer' do
        tx.update(goal_id: goal.id, transfer_id: 123)
        expect(Transactions::GoalAdjuster).to_not receive(:new)
        r = subject.resolve(id: tx.id, clear_goal: true)
        expect(r.transaction.id).to eq tx.id
        expect(r.transaction.goal_id).to eq goal.id
        expect(r.errors).to eq [
             {
               path: %w[attributes goalId],
               message:
                 "You can't unassociate from that goal. This transaction is from a transfer to that goal."
             }
           ]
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
