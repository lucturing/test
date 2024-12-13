require 'rails_helper'

RSpec.describe Subaccounts::ContributionPresenter do
  subject { described_class.new(record) }

  describe '#to_h' do
    context 'when record is a Transfer' do
      let(:record) do
        create(:transfer, amount_in_cents: 100_00, process_on: Date.tomorrow)
      end
      it 'returns the correct hash' do
        expect(subject.to_h).to eq(
          contribution_type: 'Transfer',
          id: record.id,
          amount_in_cents: 100_00,
          owner: record.creator,
          name: 'One-time',
          date: Date.tomorrow,
          frequency: 'onetime'
        )
      end
    end

    context 'when record is an Automation' do
      let(:record) do
        create(:automation, name: 'Cat Food Payroll')
      end
      it 'returns the correct hash' do
        expect(subject.to_h).to eq(
          contribution_type: 'Automation',
          id: record.id,
          amount_in_cents: record.amount_in_cents,
          owner: record.creator,
          name: 'Cat Food Payroll',
          date: record.next_predicted_date,
          frequency: record.frequency
        )
      end
    end

    context 'when record is a RecurringTransfer' do
      it 'returns the correct hash'
    end
  end
end
