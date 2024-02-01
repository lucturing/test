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
          pin_present: false,
          foreign_transaction: false
        )
      end

      it 'saves an assoicated RawCardEvent record' do
        expect(subject.process.raw_card_event).to have_attributes(
          raw_response: data
        )
      end

      # Disabled for now - enqueueing the job is causing load issues
      # it 'kicks off a fraud calc job' do
      #   expect(AccountOwnerships::FraudCalculationJob).to receive(
      #     :perform_later
      #   ).with(user_id: card.user.id, account_id: account.id)

      #   subject.process
      # end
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
        expect(subject.process.raw_card_event).to have_attributes(
          raw_response: data
        )
      end
    end

    context 'a foreign transaction' do
      let(:data) do
        {
          'id' => card_event_id,
          'amount' => '24.32',
          'status' => 'approved',
          'bank_id' => 'bank_treasuryprime',
          'card_id' => card.tp_id,
          'network' => 'mastercard',
          'currency' => 'USD',
          'merchant' => {
            'mcc': '5921',
            'mid': '520334511137457',
            'name': 'Cats R Us',
            'address': {
              'city': 'LONDON  N1 2',
              'state': 'GBR',
              'country': 'GBR',
              'postal_code': 'N1 2UQ'
            }
          },
          'trace_id' => trace_id,
          'processor' => 'marqeta',
          'created_at' => (nowish - 1.day).iso8601,
          'updated_at' => (nowish - 1.day).iso8601,
          'networkdata' => {
            'currency_code': 'USD',
            'available_balance': 0.0,
            'card_acceptor': {
              'country_code': '826'
            },
            'pos': {
              'country_code': '826', # UK
              'is_recurring': false,
              'card_presence': true
            },
            'amount': 24.32,
            'user_transaction_time': '2023-04-09T16:01:11Z',
            'acquirer_reference_data': 'MDJVRCCKU',
            'issuer_interchange_amount': 0
          },
          'message_type' => CardEvent::AUTH_CAPTURE,
          'decline_reason' => nil,
          'approved_amount' => '24.32',
          'network_created_at' => '2023-04-09T16:01:11Z'
        }
      end

      it 'sets the foreign transaction field' do
        expect(subject.process).to have_attributes(foreign_transaction: true)
      end
    end

    context 'a tokenization event' do
      let(:data) do
        {
          'id' => card_event_id,
          'amount' => '0.00',
          :'status' => 'approved',
          'bank_id' => 'bank_treasuryprime',
          'card_id' => card.tp_id,
          'network' => 'mastercard',
          'currency' => 'USD',
          'merchant' => {
            'mcc': '5969',
            'mid': 'CARD ACCPT IDC',
            'name': 'MasterCard',
            'address': {
              'city': 'St. Louis',
              'state': 'MO',
              'country': 'USA',
              'postal_code': nil
            }
          },
          'trace_id' => trace_id,
          'processor' => 'marqeta',
          'created_at' => (nowish - 1.day).iso8601,
          'updated_at' => (nowish - 1.day).iso8601,
          'networkdata' => {
            'currency_code': 'USD',
            'available_balance': 0.0,
            'digital_wallet_token': {
              'state': 'REQUESTED',
              'token': SecureRandom.uuid,
              'device': {
                'name': 'iPhone',
                'type': 'MOBILE_PHONE',
                'device_id': SecureRandom.hex(16),
                'phone_number': '1234'
              },
              'card_token': card.tp_id,
              'created_time': (nowish - 1.day).iso8601,
              'fulfillment_status': 'DECISION_GREEN',
              'last_modified_time': (nowish - 1.day).iso8601,
              'address_verification': {
                'zip': '90210',
                'street_address': '1000 Palm Blvd'
              },
              'token_service_provider': {
                'token_type': 'DEVICE_SECURE_ELEMENT',
                'correlation_id': SecureRandom.uuid,
                'pan_reference_id': SecureRandom.uuid,
                'token_reference_id': SecureRandom.uuid,
                'token_requestor_id': SecureRandom.hex(6),
                'token_requestor_name': 'APPLE_PAY'
              }
            }
          },
          'message_type' => CardEvent::TOKEN_ACTIVATION_REQUEST,
          'decline_reason' => nil,
          'approved_amount' => nil,
          'network_created_at' => (nowish - 1.day).iso8601
        }
      end

      it 'sets the tokenization fields' do
        expect(subject.process).to have_attributes(
          token_requestor_name: 'APPLE_PAY',
          token_requestor_id: a_kind_of(String),
          token_reference_id: a_kind_of(String)
        )
      end
    end
  end
end
