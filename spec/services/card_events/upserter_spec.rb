require 'rails_helper'

RSpec.describe CardEvents::Upserter do
  let_it_be(:account) { create :account }
  let_it_be(:card) { create :card, account: account, user: account.users.last }
  let(:card_event_id) { 'cnm_123abc' }
  let(:trace_id) { SecureRandom.uuid }
  let(:nowish) { Time.current.beginning_of_minute }
  let(:data) do
    {
      'message_type' => 'auth-request',
      'amount' => '123.00',
      'bank_id' => 'bank_treasuryprime',
      'org_id' => 'org_zeta_fbo',
      'decline_reason' => nil,
      'updated_at' => nowish.iso8601,
      'currency' => 'USD',
      'status' => 'approved',
      'id' => card_event_id,
      'card_id' => card.tp_id,
      'trace_id' => trace_id,
      'network' => 'mastercard',
      'network_created_at' => nil,
      'merchant' => {
        'name' => 'TARGET',
        'mcc' => '5310',
        'mid' => '1234567890',
        'address' => {
          'city' => 'NEW YORK',
          'state' => 'NY',
          'postal_code' => '10010',
          'country' => 'USA'
        }
      },
      'processor' => 'marqeta',
      'networkdata' => {
        'amount' => 123.0,
        'pos' => {
          'pin_present' => false,
          'pan_entry_mode' => 'CHIP_FALLBACK'
        },
        'type' => 'authorization',
        'fraud' => {
          'network' => {
            'transaction_risk_score' => 95,
            'transaction_risk_score_reason_code' => '22',
            'transaction_risk_score_reason_description' =>
              'Abnormal, high frequency at the same MCC'
          }
        }
      },
      'created_at' => (nowish - 1.day).iso8601,
      'atm' => nil
    }
  end

  let(:subject) { described_class.new(account: account, data: data) }

  describe '#process' do
    context 'a new card event' do
      it 'creates a new CardEvent record' do
        expect { subject.process }.to change { CardEvent.count }.by(1)
      end

      it 'saves the correct data' do
        expect(subject.process).to have_attributes(
          trace_id: trace_id,
          message_type: 'auth-request',
          network: 'mastercard',
          processor: 'marqeta',
          status: 'approved',
          currency: 'USD',
          decline_reason: nil,
          network_created_at: nil,
          clean_name: 'TARGET',
          external_created_at: nowish - 1.day,
          external_updated_at: nowish,
          external_card_id: card.tp_id,
          external_bank_id: 'bank_treasuryprime',
          external_org_id: 'org_zeta_fbo',
          amount_in_cents: 123_00,
          card: card,
          merchant: a_kind_of(Merchant),
          atm_network: nil,
          atm_network_fee_in_cents: nil,
          pan_entry_mode: 'CHIP_FALLBACK',
          pin_present: false
        )
      end

      it 'saves an assoicated RawCardEvent record' do
        expect(subject.process.raw_card_events.last).to have_attributes(
          raw_response: data
        )
      end
    end

    context 'a previously synced card event' do
      let!(:card_event) do
        create :card_event,
               external_id: card_event_id,
               status: 'the beforetimes'
      end

      it 'does not create an extra card event record' do
        expect { subject.process }.to_not change { CardEvent.count }
      end

      it 'updates the existing CardEvent record' do
        expect { subject.process }.to(
          change { card_event.reload.status }.to('approved')
        )
      end

      it 'still saves an associated RawCardEvent record if needed' do
        expect(subject.process.raw_card_events.last).to have_attributes(
          raw_response: data
        )
      end
    end
  end
end
