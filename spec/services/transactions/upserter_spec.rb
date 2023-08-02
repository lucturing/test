require 'rails_helper'

RSpec.describe Transactions::Upserter do
  let(:account) { create(:account) }
  let(:data) do
    {
      ach_id: 'ach_1234567',
      amount: '1975.00',
      balance: '256147.27',
      book_id: 'book_123',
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
      billpay_payment_id: 'bp-123',
      type_source: 'ach',
      tp_issued_check_id: 'chk_123'
    }
  end
  let!(:system_account) { create(:internal_account, :fee) }
  let(:card) { create(:card, user: account.users.first) }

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

  describe '#process' do
    it 'creates a new transaction if an existing one isnt found' do
      expect { subject.process }.to change(Tran, :count).by(1)
    end

    it 'doesnt create a transaction if the amount is for 0.00' do
      expect {
        described_class.new(
          data: {
            ach_id: 'ach_1234567',
            amount: '0.00',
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
            billpay_payment_id: 'bp-123',
            type_source: 'ach',
            tp_issued_check_id: 'chk_123'
          },
          account: account
        ).process
      }.to_not change(Tran, :count)
    end

    it 'updates the existing one if one is found with the same id except the name' do
      t = subject.process
      t.update(
        name: 'blong',
        original_name: 'blong',
        name_editor_id: account.users.first.id
      )
      expect { subject.process }.to_not change(Tran, :count)
      expect(t.reload.name).to_not eq 'ACME CORP VENDOR PMT'
      expect(t.reload.original_name).to eq 'ACME CORP VENDOR PMT'
    end

    context 'from an ach transfer' do
      let(:cp) { create(:counterparty, creator: account.users.first) }
      let(:goal) do
        create(
          :goal,
          account: account,
          user_ids: account.user_ids,
          creator: account.users.first
        )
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

      it 'stores the transfer but not goal id' do
        tran = subject.process
        expect(tran.transfer_id).to eq xfer.id
        expect(tran.goal_id).to eq nil
      end

      it 'stores the transfer creator as owner' do
        tran = subject.process
        expect(tran.owner).to eq xfer.creator
      end

      it 'runs the transfer disburser' do
        expect(Transfers::Disburser).to receive(:new).and_call_original
        expect_any_instance_of(Transfers::Disburser).to receive(:process)
        subject.process
      end
    end

    context 'from a wire transfer' do
      let(:data) do
        {
          ach_id: nil,
          amount: '1975.00',
          balance: '256147.27',
          book_id: nil,
          check_id: 'ck-123',
          check_number: '123',
          date: '2021-05-09',
          desc: 'its a wire',
          fingerprint: SecureRandom.hex,
          id: 'mtx_113333abcd',
          summary: 'wier',
          type: 'charge',
          wire: 'standard',
          wire_id: 'wr-123',
          billpay_payment_id: nil,
          type_source: 'wire'
        }
      end
      let(:wire_cp) do
        create(:counterparty, :wire, creator: account.users.first)
      end
      let!(:xfer) do
        create(
          :transfer,
          from: account,
          to: wire_cp,
          amount_in_cents: 197_500,
          creator: account.users.first,
          tp_id: data[:wire_id]
        )
      end

      it 'stores the transfer association' do
        tran = subject.process
        expect(tran.transfer_id).to eq xfer.id
        expect(tran.goal_id).to eq nil
      end

      it 'stores the transfer creator as owner' do
        tran = subject.process
        expect(tran.owner).to eq xfer.creator
      end

      it 'runs the transfer disburser' do
        expect(Transfers::Disburser).to receive(:new).and_call_original
        expect_any_instance_of(Transfers::Disburser).to receive(:process)
        subject.process
      end
    end

    context 'from a book transfer' do
      let(:data) do
        {
          ach_id: nil,
          amount: '1975.00',
          balance: '256147.27',
          book_id: 'book_123',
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
          billpay_payment_id: 'bp-123',
          type_source: 'ach'
        }
      end
      let(:other_account) { create(:account) }
      let!(:xfer) do
        create(
          :transfer,
          from: other_account,
          to: account,
          amount_in_cents: 197_500,
          creator: account.users.first,
          tp_id: data[:book_id]
        )
      end

      it 'stores the transfer association' do
        tran = subject.process
        expect(tran.transfer_id).to eq xfer.id
        expect(tran.goal_id).to eq nil
      end

      it 'stores the transfer creator as owner' do
        tran = subject.process
        expect(tran.owner).to eq xfer.creator
      end

      it 'runs the transfer disburser' do
        expect(Transfers::Disburser).to receive(:new).and_call_original
        expect_any_instance_of(Transfers::Disburser).to receive(:process)
        subject.process
      end
    end

    context 'from a check deposit' do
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
          type_source: 'ach'
        }
      end

      let!(:check_deposit) do
        create(
          :check_deposit,
          tp_id: 'ck-123',
          to: account,
          creator: account.users.first,
          amount_in_cents: 1234,
          account: account
        )
      end

      # TODO: RDC (hi kev)
      # it 'runs the check deposit disburser' do
      #   expect(CheckDeposits::Disburser).to receive(:new).and_call_original
      #   expect_any_instance_of(CheckDeposits::Disburser).to receive(:process)
      #   subject.process
      # end

      # it 'stores the check creator as owner' do
      #   tran = subject.process
      #   expect(tran.owner).to eq check_deposit.creator
      # end
    end

    context 'from a card event' do
      let(:data) do
        {
          amount: '1975.00',
          balance: '256147.27',
          date: '2017-11-27',
          desc: 'SHELL GASOLINE WOW',
          fingerprint: '2k7vxetham4i1v3ceb5vs6',
          trace_id: 'trace-id',
          id: 'mtx_113333abcd',
          summary: 'ACME CORP VENDOR PMT',
          type: 'charge',
          type_source: 'ach',
          card_id: card.tp_id
        }
      end

      let!(:card_event) do
        create(:card_event, card: card, trace_id: 'trace-id')
      end

      it 'stores the card owner as owner' do
        tran = subject.process
        expect(tran.owner).to eq account.users.first
      end
    end

    context 'from a check issue' do
      let!(:xfer) do
        create(
          :transfer,
          :paysomeone,
          :check,
          tp_id: 'check_123',
          from: account,
          amount_in_cents: 10_000,
          creator: account.users.first
        )
      end

      let(:data) do
        {
          amount: '1975.00',
          balance: '256147.27',
          issued_check_id: 'check_123',
          date: '2017-11-27',
          desc: 'EXT-XFER Sq. Nbr.: 123456',
          fingerprint: '2k7vxetham4i1v3ceb5vs6',
          id: 'mtx_113333abcd',
          summary: 'ACME CORP VENDOR PMT'
        }
      end

      it 'stores the check creator as owner' do
        tran = subject.process
        expect(tran.owner).to eq xfer.creator
      end
    end

    context 'from a check issue fee' do
      let(:check_issue) do
        create(
          :transfer,
          :paysomeone,
          :check,
          from: account,
          amount_in_cents: 10_000,
          creator: account.users.first
        )
      end

      let!(:xfer) do
        create(
          :transfer,
          from: account,
          to: system_account,
          tp_id: 'book_123',
          source:
            create(
              :internal_adjustment,
              code: Fee::CHECK_ISSUE_KEY,
              source: check_issue
            ),
          amount_in_cents: 3_00
        )
      end
      let(:data) do
        {
          amount: '1975.00',
          balance: '256147.27',
          book_id: 'book_123',
          date: '2017-11-27',
          desc: 'EXT-XFER Sq. Nbr.: 123456',
          fingerprint: '2k7vxetham4i1v3ceb5vs6',
          id: 'mtx_113333abcd',
          summary: 'ACME CORP VENDOR PMT',
          type: 'charge',
          type_source: 'ach'
        }
      end
      it 'stores the transfer but not goal id' do
        tran = subject.process
        expect(tran.transfer_id).to eq xfer.id
        expect(tran.goal_id).to eq nil
      end

      it 'stores the transfer creator as owner' do
        tran = subject.process
        expect(tran.owner).to eq check_issue.creator
      end

      it 'runs the transfer disburser' do
        expect(Transfers::Disburser).to receive(:new).and_call_original
        expect_any_instance_of(Transfers::Disburser).to receive(:process)
        subject.process
      end
    end
  end
end
