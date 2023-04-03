require 'rails_helper'

RSpec.describe Accounts::RecurringIdentifier do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }

  let(:subject) { described_class.new(account: account) }

  describe '#new' do
    it 'requires an account arg' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#items' do
    context 'for bills flow' do
      it 'returns the possible bills' do
        identifier = RecurringItemStreams::Bills.new(account: account)
        expect(identifier).to receive(:items).and_return(
          [
            OpenStruct.new(
              flow: 'bill',
              last_date: Date.current,
              last_amount_in_cents: 100,
              merchant_name: 'Dominion Power',
              status: 'ACTIVE',
              first_date: Date.current,
              description: '',
              category: 'utilities',
              is_active: true,
              average_amount_in_cents: 252_20,
              transaction_ids: [123],
              frequency: 'MONTHLY'
            )
          ]
        )
        expect(RecurringItemStreams::Bills).to receive(:new).with(
          account: account
        ).and_return identifier
        expect(subject.items.map(&:merchant_name)).to eq ['Dominion Power']
      end
    end

    context 'for paycheck flow' do
      let(:subject) { described_class.new(account: account, flow: 'paycheck') }

      it 'returns the possible bills' do
        identifier = RecurringItemStreams::Paychecks.new(account: account)
        expect(identifier).to receive(:items).and_return(
          [
            OpenStruct.new(
              flow: 'paycheck',
              last_date: Date.current,
              last_amount_in_cents: 100_00,
              merchant_name: 'Gusto Payroll',
              status: 'ACTIVE',
              first_date: Date.current,
              description: '',
              category: 'paycheck',
              is_active: true,
              average_amount_in_cents: 75_000,
              transaction_ids: [123],
              frequency: 'MONTHLY'
            )
          ]
        )
        expect(RecurringItemStreams::Paychecks).to receive(:new).with(
          account: account
        ).and_return identifier
        expect(subject.items.map(&:merchant_name)).to eq ['Gusto Payroll']
      end
    end
  end

  describe '#process' do
    let(:item) do
      OpenStruct.new(
        flow: 'paycheck',
        last_date: Date.current,
        last_amount_in_cents: 100_00,
        merchant_name: 'Gusto Payroll',
        status: 'ACTIVE',
        first_date: Date.current,
        description: '',
        category: 'paycheck',
        is_active: true,
        average_amount_in_cents: 75_000,
        transaction_ids: [123],
        frequency: 'MONTHLY'
      )
    end

    it 'passes items to the upserter' do
      up = Accounts::RecurringStreamUpserter.new(data: item, account: account)
      expect(up).to receive(:process)
      expect(Accounts::RecurringStreamUpserter).to receive(:new).with(
        data: item,
        account: account
      ).and_return up
      expect(subject).to receive(:items).and_return [item]
      subject.process
    end
  end
end
