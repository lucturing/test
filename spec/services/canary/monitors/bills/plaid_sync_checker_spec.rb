require 'rails_helper'

RSpec.describe Canary::Monitors::Bills::PlaidSyncChecker do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:ea) { create(:external_account, creator: user) }
  let!(:bill) { create(:bill, source: ea, creator: user) }

  describe '.analyze_all' do
    it 'triggers an async feeder job for each bill' do
      expect(Canary::Feeder).to receive(:trigger).with(
        'bills.find_out_of_plaid_sync',
        { async: true, id: bill.id }
      )
      described_class.analyze_all
    end
  end

  describe '#new' do
    it 'requires a bill arg' do
      expect { described_class.new }.to raise_error ArgumentError
    end
  end

  describe '#process' do
    let(:subject) { described_class.new(bill: bill) }

    it 'does nothing if a future payment exists' do
      expect(
        bill.bill_payments.where('due_date >= ?', Date.today).exists?
      ).to eq true
      expect { subject.process }.to_not change(ErrorLog, :count)
    end

    it 'records an error log if a future payment doesnt exist' do
      bill.bill_payments.destroy_all
      expect { subject.process }.to change(ErrorLog, :count).by(1)
      er = ErrorLog.last
      expect(er).to have_attributes(
        source: bill,
        message: 'Liability Bill has not populated a future payment',
        location: 'Canary::Monitors::Bills::PlaidSyncChecker',
        data: {
          'id' => bill.id
        }
      )
    end
  end
end
