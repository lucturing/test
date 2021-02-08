require 'rails_helper'

RSpec.describe Transactions::Upserter do
  let(:account) { create(:account) }
  let(:data) do
    {
      ach_id: 'ach_1234567',
      amount: '1975.00',
      balance: '256147.27',
      check_id: 'ck-123',
      check_number: '123',
      date: '2017-11-27',
      desc: 'EXT-XFER Sq. Nbr.: 123456',
      fingerprint: '2k7vxetham4i1v3ceb5vs6',
      id: 'mtx_113333abcd',
      summary: 'ACME CORP VENDOR PMT',
      type: 'charge',
      wire: 'standard',
      wire_id: 'wr-123',
      billpay_payment_id: 'bp-123'
    }
  end

  let(:subject) { described_class.new(data: data, account: account) }

  describe '#initialize' do
    it 'expects data and account arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(data: data) }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end

    it 'casts the data hash to an openstruct' do
      expect(subject.data).to be_a OpenStruct
    end

    it 'sets the account to attributes' do
      expect(subject.account).to eq account
    end
  end

  describe '#params_from_data' do
    it 'returns the expected params hash' do
      expect(subject.params_from_data).to eq(
        {
          account_balance_in_cents: 25_614_727,
          amount_in_cents: 197_500,
          check_number: '123',
          description: 'EXT-XFER Sq. Nbr.: 123456',
          fingerprint: '2k7vxetham4i1v3ceb5vs6',
          original_name: 'ACME CORP VENDOR PMT',
          original_description: 'EXT-XFER Sq. Nbr.: 123456',
          name: 'ACME CORP VENDOR PMT',
          occurred_at: DateTime.parse('2017-11-27'),
          pending: false,
          tp_type: 'charge',
          wire: 'standard',
          account: account,
          tp_ach_id: 'ach_1234567',
          tp_check_id: 'ck-123',
          tp_wire_id: 'wr-123',
          tp_id: 'mtx_113333abcd',
          tp_billpay_payment_id: 'bp-123'
        }
      )
    end
  end

  describe '#process' do
    it 'creates a new transaction if an existing one isnt found' do
      expect { subject.process }.to change(Tran, :count).by(1)
    end

    it 'updates the existing one if one is found with the same id except the name' do
      t = subject.process
      t.update(name: 'blong', original_name: 'blong')
      expect { subject.process }.to_not change(Tran, :count)
      expect(t.reload.name).to_not eq 'ACME CORP VENDOR PMT'
      expect(t.reload.original_name).to eq 'ACME CORP VENDOR PMT'
    end

    context 'from an original transfer' do
      let(:cp) { create(:counterparty, creator: account.users.first) }
      let(:goal) do
        create(:goal, user_ids: account.user_ids, creator: account.users.first)
      end
      let!(:xfer) do
        create(
          :transfer,
          from: cp,
          to: goal,
          amount_in_cents: 197_500,
          creator: account.users.first,
          tp_id: data[:ach_id]
        )
      end

      it 'stores the transfer and goal id' do
        tran = subject.process
        expect(tran.transfer_id).to eq xfer.id
        expect(tran.goal_id).to eq goal.id
      end

      it 'runs the goal adjuster' do
        expect(Goals::Adjuster).to receive(:new).and_call_original
        expect_any_instance_of(Goals::Adjuster).to receive(:process)
        subject.process
      end

      it 'runs the transfer disburser' do
        expect(Transfers::Disburser).to receive(:new).and_call_original
        expect_any_instance_of(Transfers::Disburser).to receive(:process)
        subject.process
      end
    end

    context 'from a check' do
      let(:data) do
        {
          ach_id: 'ach_1234567',
          amount: '1975.00',
          balance: '256147.27',
          check_id: 'ck-123',
          check_number: '123',
          date: '2017-11-27',
          desc: 'EXT-XFER Sq. Nbr.: 123456',
          fingerprint: '2k7vxetham4i1v3ceb5vs6',
          id: 'mtx_113333abcd',
          summary: 'ACME CORP VENDOR PMT',
          type: 'charge'
        }
      end
      it 'runs the check deposit completion estimator' do
        check_deposit =
          create(
            :check_deposit,
            tp_id: 'ck-123',
            to: account,
            creator: account.users.first,
            amount_in_cents: 1234
          )
        comp =
          CheckDeposits::CompletionEstimator.new(check_deposit: check_deposit)
        expect(comp).to receive(:update)
        expect(CheckDeposits::CompletionEstimator).to receive(:new).with(
          check_deposit: check_deposit
        ).and_return comp
        subject.process
      end
    end
  end
end
