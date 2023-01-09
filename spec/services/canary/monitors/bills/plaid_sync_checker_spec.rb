require 'rails_helper'

RSpec.describe Canary::Monitors::Bills::PlaidSyncChecker do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:ea) { create(:external_account, creator: user, linked: true) }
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
        bill.bill_payments.where('due_date >= ?', Date.current).exists?
      ).to eq true
      expect { subject.process }.to_not change(ErrorLog, :count)
    end

    context 'when theres no future payment' do
      before { bill.bill_payments.destroy_all }

      it 'records an error log if a future payment doesnt exist' do
        expect { subject.process }.to change(ErrorLog, :count).by(1)
        er = ErrorLog.last
        expect(er).to have_attributes(
          source: bill,
          message:
            "Liability Bill #{bill.id} has not populated a future payment",
          location: 'Canary::Monitors::Bills::PlaidSyncChecker',
          data: {
            'id' => bill.id
          }
        )
      end

      it 'does nothing if the bill is inactive' do
        bill.update(deleted_at: Time.current)
        expect { subject.process }.to_not change(ErrorLog, :count)
      end

      it 'does nothing if the bill doesnt have a source liability' do
        bill.update(source: nil)
        expect { subject.process }.to_not change(ErrorLog, :count)
      end

      it 'does nothing if the bill source is unlinked' do
        bill.source.update(linked: false)
        expect { subject.process }.to_not change(ErrorLog, :count)
      end
    end

    context 'when theres too many unsynced payments' do
      before do
        bill
        bp = bill.bill_payments.first

        bp2 = bp.dup
        bp2.update!(source_synced_at: nil, due_date: 1.month.ago)

        bp3 = bp2.dup
        bp3.update!(source_synced_at: nil, due_date: 2.months.ago)
      end

      it 'records an error' do
        expect { subject.process }.to change(ErrorLog, :count).by(1)
        er = ErrorLog.last
        expect(er).to have_attributes(
          source: bill,
          message:
            "Liability Bill #{bill.id} has too many unsynced bill payments",
          location: 'Canary::Monitors::Bills::PlaidSyncChecker',
          data: {
            'id' => bill.id
          }
        )
      end
    end

    # context 'when theres too many future payments' do
    #   before do
    #     bill
    #     bp = bill.bill_payments.first
    #     bp2 = bp.dup
    #     bp2.due_date += 1.day
    #     bp2.save!
    #     bill.reload
    #   end

    #   it 'records an error' do
    #     expect { subject.process }.to change(ErrorLog, :count).by(1)
    #     er = ErrorLog.last
    #     expect(er).to have_attributes(
    #       source: bill,
    #       message:
    #         "Liability Bill #{bill.id} has too many payments in the next month",
    #       location: 'Canary::Monitors::Bills::PlaidSyncChecker',
    #       data: {
    #         'id' => bill.id
    #       }
    #     )
    #   end
    # end
  end
end
