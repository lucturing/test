require 'rails_helper'

RSpec.describe Kpis::DashboardData do
  let(:range_type) { 'month' }
  let(:start_date) { Date.today.beginning_of_month }
  let(:end_date) { Date.today.end_of_month }
  let(:subject) do
    described_class.new(
      range_start: start_date, range_end: end_date, range_type: range_type
    )
  end

  describe '#new' do
    it 'expects arguments for start date and range type' do
      expect { described_class.new }.to raise_error ArgumentError
      expect {
        described_class.new(range_start_date: start_date)
      }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#present' do
    it 'returns the expected data' do
      expect(subject.present).to eq(
        {
          apps_started_ct: 0,
          apps_submitted_ct: 0,
          apps_approved_ct: 0,
          apps_rejected_ct: 0,
          apps_manually_reviewed_ct: 0,
          cards_created_ct: 0,
          active_accounts_ct: 0,
          currently_funded_account_ct: 0,
          currently_funded_account_perc: 0,
          total_account_value: 0,
          total_debit_transaction_value: 0,
          baas_app_fees_in_cents: 0,
          baas_account_fees_in_cents: 0,
          baas_card_fees_in_cents: 0,
          baas_interchange_in_cents: 0
        }
      )
    end
  end
end
