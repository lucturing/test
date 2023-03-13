require 'rails_helper'

describe Mutations::Admin::AdminEditLimitRestriction do
  let(:admin) { create(:admin) }
  let(:card) { create(:card, account: create(:account)) }
  let(:lr) { card.reload.limit_restrictions.last }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(
          subject.resolve(
            id: lr.id,
            amount_in_cents: 2000,
            note: 'because i can'
          )
        ).to eq OpenStruct.new(
             limit_restriction: nil,
             errors: [
               { path: %w[attributes admin], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'returns an error if the LR cant be found' do
        expect(
          subject.resolve(id: 123, amount_in_cents: 2000, note: 'because i can')
        ).to eq OpenStruct.new(
             limit_restriction: nil,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'handles the update correctly' do
        expect(lr.amount_in_cents).to_not eq 2000
        expect(lr.admin_overrider).to eq nil
        expect(lr.revert_on).to eq nil
        subject.resolve(
          id: lr.id,
          amount_in_cents: 2000,
          note: 'because i can',
          revert_on: 1.week.from_now.to_date
        )
        expect(lr.reload.amount_in_cents).to eq 2000
        expect(lr.admin_overrider).to eq admin
        expect(lr.revert_on).to eq 1.week.from_now.to_date
      end
    end
  end
end
