require 'rails_helper'

RSpec.describe Transactions::Sync do
  let(:account) { create(:account, tp_id: 'abc123') }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let!(:card) { create(:card, account: account, status: 'active') }

  let(:subject) do
    described_class.new(account: account, from: 1.day.ago, to: nil)
  end

  let(:hold_data) do
    {
      'id' => 'abc123',
      'type' => 'hold',
      'amount' => '-12.23',
      'summary' => "Bob's Chicken Shack",
      'desc' => 'purchase',
      'account_id' => account.tp_id,
      'balance' => '50.00',
      'date' => Date.today.strftime('%Y-%m-%d'),
      'trace_id' => '123-123-123'
    }
  end

  let(:hold_release_data) do
    {
      'id' => 'abc123b',
      'type' => 'hold_release',
      'amount' => '12.23',
      'summary' => 'Release hold of abc123',
      'desc' => 'purchase',
      'account_id' => account.tp_id,
      'balance' => '50.00',
      'date' => Date.today.strftime('%Y-%m-%d'),
      'trace_id' => '123-123-123'
    }
  end

  let(:clearance_data) do
    {
      'id' => 'abc123c',
      'type' => 'withdrawal',
      'amount' => '-12.23',
      'summary' => "Bob's Chicken Shack",
      'desc' => 'purchase',
      'account_id' => account.tp_id,
      'balance' => '50.00',
      'date' => Date.today.strftime('%Y-%m-%d'),
      'trace_id' => '123-123-123'
    }
  end

  let(:non_card_data) do
    {
      'id' => 'abc124',
      'type' => 'deposit',
      'amount' => '40.00',
      'summary' => 'ATM Deposit',
      'desc' => 'purchase',
      'account_id' => account.tp_id,
      'balance' => '90.00',
      'date' => Date.today.strftime('%Y-%m-%d'),
      'trace_id' => nil
    }
  end

  let(:data) { [hold_data, hold_release_data, clearance_data, non_card_data] }

  before do
    user.update(push_new_charges: true)
    partner.update(push_new_charges: true)
  end

  describe '#new' do
    it 'requires an account arg' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end

    it 'stores references to associated objects for memoized access' do
      expect(subject.transactions).to eq []
    end
  end

  describe '#process' do
    it 'asks the api client for transactions in the range provided' do
      Timecop.freeze do
        obj =
          described_class.new(
            account: account,
            from: 1.day.ago,
            to: 1.day.from_now
          )
        expect(obj.api_client).to receive(:fetch).with(
          from: 1.day.ago,
          to: 1.day.from_now
        ).and_return []
        obj.process
      end
    end

    it 'defaults the to arg as nil' do
      Timecop.freeze do
        expect(subject.api_client).to receive(:fetch).with(
          from: 1.day.ago,
          to: nil
        ).and_return []
        subject.process
      end
    end

    context 'with tx data' do
      before do
        allow_any_instance_of(Transactions::Enricher).to receive(
          :process
        ).and_return true
      end

      it 'calls the upserter with the provided data' do
        hold_data['trace_id'] = nil
        expect(subject).to receive(:tx_data).at_least(1).times.and_return [
                      hold_data
                    ]
        up = Transactions::Upserter.new(account: account, data: hold_data)
        expect(up).to receive(:process).and_call_original
        expect(Transactions::Upserter).to receive(:new).with(
          account: account,
          data: hold_data
        ).and_return up
        subject.process
      end

      it 'calls the TranEvent upserter if it has a trace id' do
        expect(subject).to receive(:tx_data).at_least(1).times.and_return [
                      hold_data
                    ]
        up = TranEvents::Upserter.new(account: account, data: hold_data)
        expect(up).to receive(:process).and_call_original
        expect(TranEvents::Upserter).to receive(:new).with(
          account: account,
          data: hold_data
        ).and_return up
        subject.process
      end

      it 'processes multiple pieces of data with the correct upserter' do
        expect(subject).to receive(:upsert).with(hold_data)
        expect(subject).to receive(:upsert).with(hold_release_data)
        expect(subject).to receive(:upsert).with(clearance_data)
        expect(subject).to receive(:upsert).with(non_card_data)
        expect(subject).to receive(:tx_data).at_least(1).times.and_return data
        subject.process
      end

      context 'miser specifically' do
        before { account.update(bank_client: 'miser') }

        it 'calls the upserter with the provided data' do
          hold_data['trace_id'] = nil
          expect(subject).to receive(:tx_data).at_least(1).times.and_return [
                        hold_data
                      ]
          up = Transactions::Upserter.new(account: account, data: hold_data)
          expect(up).to receive(:process).and_call_original
          expect(Transactions::Upserter).to receive(:new).with(
            account: account,
            data: hold_data
          ).and_return up
          subject.process
        end

        it 'calls the upserter with the provided data even when a trace_id is present' do
          expect(hold_data['trace_id']).to_not eq nil
          expect(subject).to receive(:tx_data).at_least(1).times.and_return [
                        hold_data
                      ]
          up = Transactions::Upserter.new(account: account, data: hold_data)
          expect(up).to receive(:process).and_call_original
          expect(Transactions::Upserter).to receive(:new).with(
            account: account,
            data: hold_data
          ).and_return up
          subject.process
        end
      end
    end
  end

  describe '#type_order' do
    it 'returns the expected order' do
      expect(subject).to receive(:tx_data).at_least(1).times.and_return data
      expect(subject.type_order).to eq %w[hold hold_release withdrawal deposit]
    end
  end

  describe '#grouped_sets' do
    it 'returns the correct set groupings' do
      expect(subject).to receive(:tx_data).at_least(1).times.and_return data
      expect(subject.grouped_sets).to eq(
        {
          'hold' => [hold_data],
          'hold_release' => [hold_release_data],
          'deposit' => [non_card_data],
          'withdrawal' => [clearance_data]
        }
      )
    end
  end

  describe '#upsert_set' do
    it 'safely handles a pre-defined type to use that has no trans that match' do
      expect(subject).to receive(:tx_data).at_least(1).times.and_return [
                    non_card_data
                  ]
      expect(subject.type_order.include?('hold')).to eq true
      expect(subject).to_not receive(:upsert)
      expect { subject.upsert_set('hold') }.to_not raise_error
    end
  end

  describe '#api_client' do
    it 'initializes and memoizes the treasury client' do
      expect(Accounts::TransactionsFetcher).to receive(:new)
        .with(account: account)
        .and_call_original
      subject.api_client
      expect(Accounts::TransactionsFetcher).to_not receive(:new)
      subject.api_client
    end
  end
end
