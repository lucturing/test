require 'rails_helper'

RSpec.describe Reports::Handlers::FeeRow do
  let(:account) { create(:account) }
  let(:internal_account) { create(:internal_account) }
  let!(:adj) do
    create(
      :internal_adjustment,
      from: account,
      to: internal_account,
      amount_in_cents: 300,
      creator: Admin.system_account,
      processing_completed_at: Time.current
    )
  end

  let(:report) do
    Report.create(generation_date: Date.today, requester: create(:admin))
  end

  let(:subject) do
    described_class.new(ia: adj, generation_date: report.generation_date)
  end

  describe '#new' do
    it 'requires an internal adjustment and generation date' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#row_data' do
    it 'generates a row as a hash' do
      expect(adj).to receive(:source_type).and_return 'Transfer'
      expect(subject.row_data).to eq(
        {
          'ID' => adj.id,
          'From ID' => account.id,
          'From Mask' => account.mask,
          'To ID' => internal_account.id,
          'To Mask' => internal_account.mask,
          'Amount' => '$3.00',
          'Code' => Fee::WIRE_KEY,
          'Source Type' => 'Transfer',
          'Processed At' => adj.processing_completed_at.to_date
        }
      )
    end
  end
end
