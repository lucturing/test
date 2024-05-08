require 'rails_helper'

RSpec.describe InternalAdjustments::Refunder, :include_vault_client do
  let(:account) { create(:account, last_available_balance: 1000_00) }
  let(:internal_account) { create(:internal_account) }
  let(:ia) do
    create(
      :internal_adjustment,
      from: account,
      to: internal_account,
      processing_completed_at: Time.current,
      code: Fee::WIRE_KEY,
      amount_in_cents: 3000
    )
  end

  let(:subject) { described_class.new(ia: ia) }
  let(:refund_ia) do
    InternalAdjustment.find_by(idempotency_key: ia.reversal_idempotency_key)
  end
  describe '#process' do
    it 'does nothing if the ia is not yet processed' do
      ia.update(processing_completed_at: nil)
      expect(subject.process).to eq false
      expect(subject.errors).to eq [
           {
             internal_adjustment:
               'InternalAdjustment has not completed processing'
           }
         ]
    end

    it 'creates a refund IA' do
      subject.process
      expect(refund_ia).to have_attributes(
        {
          from: internal_account,
          to: account,
          amount_in_cents: 3000,
          code: Fee::WIRE_RETURN_KEY,
          reason: Fee::WIRE_RETURN_KEY
        }
      )
    end

    it 'processes the transfer thats being created, as this is the charging cycle' do
      subject.process
      expect(refund_ia.processing_completed_at).to be_present
    end

    it 'doesnt mark the refund IA as processed if something goes wrong with the processing' do
      expect(Transfers::Processor).to receive_message_chain(
        :new,
        :process
      ).and_return nil
      subject.process
      expect(refund_ia.reload.processing_completed_at).to eq nil
    end
  end
end
