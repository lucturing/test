# == Schema Information
#
# Table name: raw_card_events
#
#  id            :bigint           not null, primary key
#  raw_response  :jsonb
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  card_event_id :bigint
#
# Indexes
#
#  index_raw_card_events_on_card_event_id  (card_event_id) UNIQUE
#
FactoryBot.define do
  factory :raw_card_event do
    transient do
      card_present { false }
      fraud_risk_score { nil }
    end

    trait :ecommerce do
      raw_response do
        {
          'message_type' => 'auth-clear',
          'merchant' => {
            'address' => {
              'country' => 'PAK'
            }
          },
          'networkdata' =>
            {
              'transaction_metadata' => {
                'payment_channel' => 'ECOMMERCE'
              }
            }.merge(
              if fraud_risk_score.present?
                {
                  'fraud' => {
                    'network' => {
                      'transaction_risk_score' => fraud_risk_score
                    }
                  }
                }
              else
                {}
              end
            )
        }
      end
    end

    trait :foreign_merchant_auth do
      raw_response do
        {
          'message_type' => 'auth-request',
          'merchant' => {
            'address' => {
              'country' => 'PAK'
            }
          },
          'networkdata' =>
            {
              'pos' => {
                'card_presence' => card_present ? 'present' : nil
              },
              'card_acceptor' => {
                'country_code' => 'PAK'
              }
            }.merge(
              if fraud_risk_score.present?
                {
                  'fraud' => {
                    'network' => {
                      'transaction_risk_score' => fraud_risk_score
                    }
                  }
                }
              else
                {}
              end
            )
        }
      end
    end

    trait :foreign_merchant_capture do
      raw_response do
        {
          'message_type' => 'auth-clear',
          'merchant' => {
            'address' => {
              'country' => 'PAK'
            }
          },
          'networkdata' =>
            { 'card_acceptor' => { 'country_code' => 'PAK' } }.merge(
              if fraud_risk_score.present?
                {
                  'fraud' => {
                    'network' => {
                      'transaction_risk_score' => fraud_risk_score
                    }
                  }
                }
              else
                {}
              end
            )
        }
      end
    end

    trait :domestic_merchant_auth do
      raw_response do
        {
          'message_type' => 'auth-request',
          'merchant' => {
            'address' => {
              'country' => 'USA'
            }
          },
          'networkdata' =>
            {
              'pos' => {
                'card_presence' => card_present ? 'present' : nil
              },
              'card_acceptor' => {
                'country_code' => 'USA'
              }
            }.merge(
              if fraud_risk_score.present?
                {
                  'fraud' => {
                    'network' => {
                      'transaction_risk_score' => fraud_risk_score
                    }
                  }
                }
              else
                {}
              end
            )
        }
      end
    end

    trait :domestic_merchant_capture do
      raw_response do
        {
          'message_type' => 'auth-clear',
          'merchant' => {
            'address' => {
              'country' => 'USA'
            }
          },
          'networkdata' =>
            { 'card_acceptor' => { 'country_code' => 'USA' } }.merge(
              if fraud_risk_score.present?
                {
                  'fraud' => {
                    'network' => {
                      'transaction_risk_score' => fraud_risk_score
                    }
                  }
                }
              else
                {}
              end
            )
        }
      end
    end
  end
end
