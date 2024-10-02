require 'rails_helper'

RSpec.describe Transactions::BillAssignment do
  let_it_be(:today) { Date.new(2024, 9, 2) } # monday
  let_it_be(:user, reload: true) { create :user }
  let_it_be(:account) { create :account, owners: [user] }
  let_it_be(:bill) do
    create :bill,
           :skip_payment_creation,
           frequency: 'weekly',
           account:
  end
  let_it_be(:expired_bp) do
    create :bill_payment,
           bill:,
           due_date: today - 31.days
  end
  let_it_be(:past_due_bp) do
    create :bill_payment,
           bill:,
           due_date: today - 1.week
  end
  let_it_be(:due_bp) do
    create :bill_payment,
           bill:,
           due_date: today
  end
  let_it_be(:future_bp) do
    create :bill_payment,
           bill:,
           due_date: today + 1.week
  end
  let_it_be(:skipped_bp) do
    create :bill_payment,
           bill:,
           due_date: today + 2.weeks,
           status: 'skipped'
  end

  subject { described_class.new(transaction:, bill:) }

  describe '#matching_payment' do
    let(:transaction) { create :tran, occurred_at:, account: }
    context 'when the transaction occurred today' do
      let(:occurred_at) { today }
      it 'returns the payment closest in date to the tx' do
        expect(subject.matching_payment).to eq due_bp
      end
    end

    context 'when the transaction occurred in the past' do
      let(:occurred_at) { today - 1.week }
      it 'returns the payment closest in date to the tx' do
        expect(subject.matching_payment).to eq past_due_bp
      end
    end

    context 'when the transaction occurred in the future' do
      let(:occurred_at) { today + 1.week }
      it 'returns the payment closest in date to the tx' do
        expect(subject.matching_payment).to eq future_bp
      end
    end

    context 'when the closet payment is skipped' do
      let(:occurred_at) { today + 2.weeks }
      it 'returns the closest eligible payment in date to the tx' do
        expect(subject.matching_payment).to eq future_bp
      end
    end
  end
end
