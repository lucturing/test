require 'rails_helper'

RSpec.describe Bills::Progress do
  let(:account) { create(:account, bill_reserve_window_days: 2) }
  let(:bill) { create(:bill, :skip_payment_creation, :manual, account:) }
  let(:subject) { described_class.new(bill) }

  describe '#underfunded?' do
    context 'when upcoming payments are in the reserve window' do
      before do
        create(
          :bill_payment,
          bill:,
          account:,
          amount_in_cents: 10_00,
          due_date: 1.day.from_now
        )
      end

      it 'returns true' do
        expect(subject.underfunded?).to be true
      end
    end

    context 'when no upcoming payments are in the reserve window' do
      before do
        create(
          :bill_payment,
          bill:,
          account:,
          amount_in_cents: 10_00,
          due_date: 3.days.from_now
        )
      end

      it 'returns false' do
        expect(subject.underfunded?).to be false
      end
    end
  end
end
