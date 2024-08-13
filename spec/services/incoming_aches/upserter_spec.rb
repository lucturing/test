require 'rails_helper'

RSpec.describe IncomingAches::Upserter do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }

  subject { described_class.new(data:, account:) }

  describe '#process' do
    let(:data) do
      {
        id: 'the-records-id',
        amount: '100.00',
        account_id: account.tp_id,
        account_type: 'checking',
        bank_id: 'bank_id',
        company_desc: 'Paycheck Payroll',
        company_id: 'company_id',
        company_name: 'company_name',
        description: 'description',
        direction: 'credit',
        effective_date: Date.today,
        name: 'A Paycheck',
        org_id: 'ord_id',
        original_transaction_id: nil,
        related_transaction_ids: [],
        sec_code: 'ppd',
        status: 'pending',
        trace_number: SecureRandom.hex(15),
        nacha_body: { 'some' => 'data' }
      }
    end
    it 'calls the paycheck detector' do
      expect(IncomingAches::PaycheckDetector).to receive(:new)
        .and_call_original

      subject.process
    end

    context 'when the record is not new' do
      let!(:incoming_ach_datum) do
        create :incoming_ach_datum,
               account:,
               name: 'A Paycheck',
               status: 'pending',
               external_id: 'the-records-id'
      end

      context 'when the status has not changed' do
        it 'does not call the paycheck upserter' do
          expect(IncomingAches::PaycheckDetector).not_to receive(:new)
          expect(PaycheckStreams::Upserter).not_to receive(:new)

          subject.process
        end
      end

      context 'when the status has changed' do
        let(:txn) { create :tran, account:, tp_id: 'the-tx-records-id' }
        let(:data) do
          {
            id: 'the-records-id',
            amount: '100.00',
            account_id: account.tp_id,
            account_type: 'checking',
            bank_id: 'bank_id',
            company_desc: 'Paycheck Payroll',
            company_id: 'company_id',
            company_name: 'company_name',
            description: 'description',
            direction: 'credit',
            effective_date: Date.today,
            name: 'Some One',
            org_id: 'ord_id',
            original_transaction_id: 'the-tx-records-id',
            related_transaction_ids: ['the-tx-records-id'],
            sec_code: 'ppd',
            status: 'done',
            trace_number: SecureRandom.hex(15),
            nacha_body: { 'some' => 'data' }
          }
        end

        it 'calls the paycheck upserter' do
          expect(IncomingAches::PaycheckDetector).to receive(:new)
            .and_call_original
          expect(PaycheckStreams::Upserter).to receive(:new)
            .and_call_original

          subject.process
        end
      end
    end
  end
end
