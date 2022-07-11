require 'rails_helper'

RSpec.describe InternalAdjustments::Processor do
  let(:account) { create(:account) }
  let(:internal_account) { create(:internal_account) }
  let(:ia) do
    create(
      :internal_adjustment,
      from: account,
      to: internal_account,
      amount_in_cents: 3000
    )
  end

  let(:subject) { described_class.new(ia: ia) }

  describe '#new' do
    it 'requires the adjustment' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    it 'does nothing if the ia is already processing' do
      ia.update(processing_initiated_at: Time.current)
      expect(subject.process).to eq nil
      expect(subject.errors).to eq [{ ia: 'Has already been processed' }]
    end

    it 'does nothing if the ia is already processed' do
      ia.update(
        processing_initiated_at: Time.current,
        processing_completed_at: Time.current
      )
      expect(subject.process).to eq nil
      expect(subject.errors).to eq [{ ia: 'Has already been processed' }]
    end

    it 'cancels the IA and stops if there is an interruption' do
      card_event = create(:card_event, tran: nil)
      ia.update(source: card_event, code: 'out_of_network_atm_fee')
      expect(subject.process).to eq nil
      expect(subject.errors).to eq [
           {
             interruption:
               'CardEvent does not have associated transaction data to fact check charge-ability.'
           }
         ]
      expect(ia.reload.status).to eq 'canceled'
      expect(ia.canceled_at).to be_present
      expect(
        ia.error_message
      ).to eq 'CardEvent does not have associated transaction data to fact check charge-ability.'
    end

    it 'sets the processing initiated time' do
      allow(Transfers::Processor).to receive_message_chain(:new, :process)
      expect(ia.processing_initiated_at).to eq nil
      subject.process
      expect(ia.processing_initiated_at).to_not eq nil
    end

    it 'creates a book transfer with the expected attributes' do
      allow(Transfers::Processor).to receive_message_chain(:new, :process)
      expect { subject.process }.to change(Transfer, :count).by(1)
      expect(subject.xfer).to have_attributes(
        {
          from: account,
          to: internal_account,
          amount_in_cents: 3000,
          process_on: Date.current,
          creator: ia.creator,
          source_ownership_overrider: ia.creator,
          service: 'on-demand',
          source: ia,
          idempotency_key: "#{ia.idempotency_key}-processing"
        }
      )
    end

    it 'processes the transfer thats being created, as this is the charging cycle' do
      expect(Transfers::Processor).to receive_message_chain(:new, :process)
      subject.process
    end

    it 'doesnt mark the IA as processed if something goes wrong with the processing' do
      expect(Transfers::Processor).to receive_message_chain(
        :new,
        :process
      ).and_return nil
      expect { subject.process }.to_not change(ia, :processing_completed_at)
    end

    it 'stores errors if the transfer cant be persisted' do
      subject # init
      subject.xfer.amount_in_cents = nil
      subject.process

      expect(ia.reload.processing_completed_at).to eq nil
      expect(subject.errors).to eq [
           {
             field: 'amount_in_cents',
             error: "can't be blank, is not a number"
           }
         ]
    end
  end
end
