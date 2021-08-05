require 'rails_helper'

RSpec.describe Reports::Handlers::FeesCsv do
  let(:account) { create(:account) }
  let(:internal_account) { create(:internal_account) }
  let!(:adj) do
    create(
      :internal_adjustment,
      from: account,
      to: internal_account,
      amount_in_cents: 300,
      creator: Admin.system_account
    )
  end

  let(:report) do
    Report.create(generation_date: Date.today, requester: create(:admin))
  end

  let(:subject) { described_class.new(report: report) }

  describe '#new' do
    it 'requires a report' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#csv_data' do
    it 'generates csv data' do
      expect(subject.csv_data).to_not be_empty
    end
  end
end
