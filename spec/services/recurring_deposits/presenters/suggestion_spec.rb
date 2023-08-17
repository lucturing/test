require 'rails_helper'

RSpec.describe RecurringDeposits::Presenters::Suggestion do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  let(:tx) { create :tran, account: account }
  let(:last_month) { 1.month.ago }
  subject do
    described_class.new(
      latest_tran: tx,
      average_amount_in_cents: 100,
      frequency: 'monthly',
      first_date: last_month,
      next_predicted_date: Date.today + 1.month,
      date_editable: false
    )
  end

  describe '#to_h' do
    it 'returns the right data' do
      expect(subject.to_h).to eq(
        id: tx.id,
        average_amount_in_cents: 100,
        frequency: 'monthly',
        first_date: last_month,
        next_predicted_date: Date.today + 1.month,
        last_amount_in_cents: tx.amount_in_cents,
        name: tx.name,
        last_date: tx.bank_timestamp,
        date_editable: false
      )
    end
  end
end
