require 'rails_helper'

RSpec.describe CardEvents::Upserter do
  let_it_be(:user) { create :user, :with_partner, :with_account }
  let_it_be(:account) { user.accounts.first }
  let_it_be(:card) do
    create :card, user: user, account: account, external_id: 'card_1234lolhi'
  end
  let(:data) do
    {
      :message_type => 'auth-clear-request',
      :amount => '100.00',
      :bank_id => 'bank_treasuryprime',
      :org_id => 'org_zeta_fbo',
      :decline_reason => nil,
      :updated_at => Date.current.iso8601,
      :currency => 'USD',
      :status => 'approved',
      :id => 'cnm_123abc',
      :card_id => card.external_id,
      :trace_id => '7916ecf0-79f5-4aec-ac19-3e085e2c2afd',
      :network => 'pulse',
      :network_created_at => nil,
      :merchant => {
        'name' => 'PETCO',
        'mcc' => '5995',
        'mid' => '000000000344411',
        'address' => {
          'city' => 'KINGSTON',
          'state' => 'NY',
          'postal_code' => nil,
          'country' => 'USA'
        }
      },
      :processor => 'marqeta',
      :decline_reason => 'Denied By Card Controls: Usage Limit Reached',
      :networkdata => {
        'amount' => 100.00,
        'gpa_order' => {},
        'card-processor' => 'marqeta',
        'card_acceptor' => {},
        'user_token' => 'tprime_cdhd_1t5amem4r10',
        'settlement_date' => Date.current.iso8601,
        'network_reference_id' => '1234567890',
        'card_token' => "tprime_#{card.external_id}",
        'created_time' => Date.current.iso8601,
        'pos' => {
          'card_presence' => true,
          'card_holder_presence' => true,
          'partial_approval_capable' => true,
          'pan_entry_mode' => 'CHIP_FALLBACK',
          'pin_present' => false
        },
        'type' => 'pindebit',
        'state' => 'COMPLETION',
        'user_transaction_time' => '2022-09-01T23:03:57Z',
        'network' => 'PULSE',
        'gpa' => {},
        'currency_code' => 'USD',
        'fraud' => {
          'network': {
            'transaction_risk_score': 95,
            'transaction_risk_score_reason_code': '22',
            'transaction_risk_score_reason_description':
              'Abnormal, high frequency at the same MCC'
          }
        }
      },
      :created_at => '2022-09-01T23:03:58Z',
      'atm' => {
        'network' => 'mastercard',
        'network_fee' => '3.75'
      }
    }
  end
  subject { described_class.new(account: account, data: data) }

  describe '#process' do
    it 'extracts the expected data from the payload' do
      expect(subject.process).to have_attributes
    end
  end
end
