require 'rails_helper'

RSpec.describe Reports::Handlers::UserIndexCsv do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let(:admin) { create(:admin) }

  let(:report) do
    Report.create(generation_date: Date.current, requester: admin)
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
