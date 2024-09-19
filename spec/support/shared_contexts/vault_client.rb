RSpec.shared_context 'vault client', shared_context: :metadata do
  let(:vault_client) do
    instance_double(
      'Vault::Client',
      person_application_api:
        instance_double(
          'Vault::Interfaces::Treasury::PersonApplication',
          create: pa_create_response
        ),
      check_api:
        instance_double(
          'Vault::Interfaces::Treasury::Check',
          create: check_create_response
        ),
      person_api: instance_double('Vault::Interfaces::Treasury::Person'),
      apply_api:
        instance_double(
          'Vault::Interfaces::Treasury::Apply',
          create: apply_create_response,
          get: apply_get_response
        ),
      ach_api:
        instance_double(
          'Vault::Interfaces::Treasury::Ach',
          create: ach_get_response
        ),
      account_api:
        instance_double(
          'Vault::Interfaces::Treasury::Account',
          get: account_get_response,
          request_close: account_get_response,
          daily_balance: account_balances_response
        ),
      astra_authorize_api:
        instance_double(
          'Vault::Interfaces::Astra::Authorize',
          authorize:
            build(
              :api_response,
              body: {
                'access_token': 'abc123',
                'expires_in': 7200,
                'refresh_token': 'abc123',
                'token_type': 'Bearer'
              }
            ),
          refresh:
            build(
              :api_response,
              body: {
                'access_token': 'abc123',
                'expires_in': 7200,
                'refresh_token': 'abc123',
                'token_type': 'Bearer'
              }
            )
        ),
      astra_user_intent_api:
        instance_double(
          'Vault::Interfaces::Astra::UserIntent',
          create: build(:api_response, body: {
                          'id': 'string',
                          'status': 'approved'
                        }),
          get:
            build(
              :api_response,
              body: {
                'id': 'string',
                'user_id': 'string',
                'email': 'string',
                'phone': 'string',
                'first_name': 'string',
                'last_name': 'string',
                'preferred_first_name': 'string',
                'preferred_last_name': 'string',
                'preferred_pronouns': 'string',
                'status': 'approved',
                'kyc_type': 'receive-only'
              }
            )
        ),
      astra_cards_api:
        instance_double(
          'Vault::Interfaces::Astra::Cards',
          all:
            build(
              :api_response,
              body: {
                'count': 0,
                'cards': [astra_card_response_body],
                'next_cursor_id': 'string',
                'has_next_page': true
              }
            ),
          create: build(:api_response, body: astra_card_response_body),
          get: build(:api_response, body: astra_card_response_body)
        ),
      astra_identity_api:
        instance_double(
          'Vault::Interfaces::Astra::Identity',
          get_token: build(:api_response, body: { token: 'abc123' }),
          authorize:
            build(
              :api_response,
              body: {
                'access_token': 'access_token_abc123',
                'expires_in': 7200,
                'refresh_token': 'refresh_token_abc123',
                'token_type': 'Bearer'
              }
            )
        ),
      astra_routines_api:
        instance_double(
          'Vault::Interfaces::Astra::Routines',
          create_account_to_card:
            build(:api_response, body: astra_routine_response_body),
          create_card_to_card:
            build(:api_response, body: astra_routine_response_body)
        ),
      card_api:
        instance_double(
          'Vault::Interfaces::Treasury::Card',
          create: card_create_response,
          get: card_update_response
        ).tap do |dbl|
          allow(dbl).to receive(:update) { |id:, params:|
            build(
              :api_response,
              status: 200,
              body:
                {
                  id:,
                  status: 'active',
                  last4: '1234',
                  pin_is_set: false
                }.merge(params)
            )
          }
        end,
      digital_wallet_api:
        instance_double(
          'Vault::Interfaces::Treasury::DigitalWallet',
          get_tokens: build(:api_response, body: { tokens: [] }),
          get_token: build(:api_response, body: digital_wallet_token_body),
          provision_apple: build(:api_response, body: {}),
          provision_google: build(:api_response, body: {})
        ).tap do |dbl|
          allow(dbl).to receive(:update_token) { |id:, status:|
            build(
              :api_response,
              status: 200,
              body: digital_wallet_token_body.merge({ id:, status: })
            )
          }
        end,
      astra_transfers_api:
        instance_double(
          'Vault::Interfaces::Astra::Transfers',
          all: build(:api_response, body: {}),
          get: build(:api_response, body: { transfers: [] }),
          cancel: build(:api_response, body: {})
        ),
      bill_counterparty_api:
        instance_double(
          'Vault::Interfaces::BillCounterparty',
          get: bill_counterparty_get_response,
          create: bill_counterparty_get_response
        ),
      counterparty_api:
        instance_double(
          'Vault::Interfaces::Counterparty',
          get: counterparty_get_response,
          create: counterparty_get_response
        ),
      book_api:
        instance_double(
          'Vault::Interfaces::Treasury::Book',
          get: ach_get_response,
          create: ach_get_response
        ),
      ofac_screening_api:
        instance_double(
          'Vault::Interfaces::Alloy::OfacScreening',
          enroll: ofac_screening_response
        ),
      kyc_api:
        instance_double(
          'Vault::Interfaces::Treasury::Kyc',
          get: kyc_response,
          all: kyc_response
        ),
      affirm_user_api:
        instance_double(
          'Vault::Interfaces::Affirm::User',
          create: affirm_create_response,
          get_status: affirm_get_status_response
        ),
      health_check_api:
        instance_double(
          'Vault::Interfaces::Treasury::HealthCheck',
          get: 'up',
          online?: true
        )
    )
  end

  let(:not_found_response) do
    Vault::Responses::Generic.new(OpenStruct.new(status: 404, body: '{}'))
  end

  let(:astra_card_response_body) do
    {
      'id': SecureRandom.uuid,
      'address_verified': true,
      'card_company': 'Visa',
      'card_type': 'debit',
      'city': 'Nokesville',
      'created': Time.current.iso8601,
      'expiration_date': '10/24',
      'first_name': 'Blob',
      'first_six_digits': '123456',
      'last_four_digits': '7890',
      'last_name': 'Blobbo',
      'pull_enabled': true,
      'push_enabled': true,
      'removed': false,
      'review_status': 'approved',
      'state': 'NY',
      'status': 'approved',
      'street_line_1': '123 3rd St',
      'street_line_2': nil,
      'zip_code': '10010'
    }
  end

  let(:astra_routine_response_body) do
    {
      'active': true,
      'amount': 100_00,
      'created': Time.current.iso8601,
      'id': SecureRandom.uuid,
      'type': 'ach_credit',
      'blocked': false,
      'debit_fee_percent': 0.00,
      'destination_id': SecureRandom.uuid,
      'destination_user_id': SecureRandom.uuid,
      'name': 'Transfer #123',
      'payment_route': 'zeta',
      'source_id': SecureRandom.uuid,
      'start_date': Time.current.iso8601,
      'status': 'approved'
    }
  end

  let(:pa_create_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new({ status: 200, body: { id: SecureRandom.hex }.to_json })
    )
  end

  let(:kyc_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        status: 200,
        body: {
          data: [
            {
              'alloy': {
                'status': 'pending',
                'entity_token': 'entity_token'
              },
              'alloy_full': {},
              'apply_true': nil,
              'created_at': '2019-12-11T20:34:11Z',
              'id': 'akyc_11f7av5311234',
              'kyc_product_id': 'akpt_1209bga8she6',
              'middesk': nil,
              'middesk_full': nil,
              'object_id': 'apsn_person_application_id',
              'object_type': 'person',
              'updated_at': '2020-01-08T17:31:50Z'
            }
          ]
        }.to_json
      )
    )
  end

  let(:ofac_screening_response) do
    Vault::Responses::Alloy.new(
      OpenStruct.new(
        {
          status: 201,
          body: {
            status_code: 201,
            evaluation_token: 'S-wltdlT3X7YvcPGlg3kMp',
            error: nil,
            timestamp: 1_668_611_579_049,
            application_token: 'PrXZNOKAN4uWmDGdD5Wdn8hZQQZRqsbN',
            application_version_id: 1,
            required: [],
            optional: [
              {
                'key' => 'email_address',
                'type' => 'string',
                'description' => 'Primary email address'
              }
            ],
            prompts: {},
            or: {
              'required' => [
                {
                  'key' => 'business_name',
                  'type' => 'string',
                  'description' => 'Business name',
                  'regex' => '',
                  'message' =>
                    '"value" must contain at least one of [business_name, name_first]'
                }
              ]
            },
            supplied: {},
            formatted: {
              'age' => nil
            }
          }.to_json
        }
      )
    )
  end

  let(:check_create_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        status: 200,
        body: {
          id: SecureRandom.hex,
          status: 'pending',
          check_number: '12345' # may not have this until status moves to sent
        }.to_json
      )
    )
  end

  let(:ach_get_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        status: 200,
        body: { id: 'good_treasury_id', status: 'pending' }.to_json
      )
    )
  end

  let(:affirm_create_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        status: 200,
        body: { account_creation_url: 'http://open.account.plz' }.to_json
      )
    )
  end

  let(:affirm_get_status_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        status: 200,
        body: {
          state: Affirm::Status::NEEDS_CREATION,
          call_to_action: {
            title: 'Test',
            action_url: 'https://cats.are.cool'
          },
          active_card: nil,
          prequalified_amount: nil
        }.to_json
      )
    )
  end

  let(:apply_create_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        {
          status: 200,
          body: {
            id: 'tp-account-app-id',
            status:
              if defined?(tp_apply_status)
                tp_apply_status
              else
                Treasury::Utils::APPROVED_STATUS
              end,
            account_id:
              defined?(tp_account_id) ? tp_account_id : 'tp-account-id',
            bankdata: {
              'kyc_person_status' => 'pending'
            }
          }.to_json
        }
      )
    )
  end

  let(:apply_get_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        {
          status: 200,
          body: {
            id: 'tp-account-app-id',
            status:
              if defined?(tp_apply_status)
                tp_apply_status
              else
                Treasury::Utils::APPROVED_STATUS
              end,
            account_id:
              defined?(tp_account_id) ? tp_account_id : 'tp-account-id',
            bankdata: {
              'kyc_person_status' => Treasury::Utils::APPROVED_STATUS
            }
          }.to_json
        }
      )
    )
  end

  let(:account_get_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        {
          status: 200,
          body: {
            id: 'tp-account-id',
            status: 'approved',
            account_id: 'tp-account-id',
            account_number: '12345678910',
            routing_number: '021000021',
            name: 'Bananas McClane',
            available_balance:
              defined?(tp_account_balance) ? tp_account_balance : 0,
            current_balance:
              defined?(tp_account_balance) ? tp_account_balance : 0,
            funded: false,
            locked: false,
            account_type: 'joint-checking',
            bankdata: {
              'kyc_person_status' => Treasury::Utils::APPROVED_STATUS
            }
          }.to_json
        }
      )
    )
  end

  let(:account_balances_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        {
          status: 200,
          body: {
            data: [
              { date: Date.yesterday.iso8601, balance: '100.00' },
              {
                date: Date.current.iso8601,
                balance:
                  defined?(tp_account_balance) ? tp_account_balance : '0.00'
              }
            ]
          }.to_json
        }
      )
    )
  end

  let(:card_create_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        status: 200,
        body: {
          id: SecureRandom.hex,
          status: 'issued',
          last4: '1234',
          pin_is_set: false
        }.to_json
      )
    )
  end

  let(:card_update_response) do
    build :api_response,
          body: {
            id: SecureRandom.hex,
            status: 'active',
            last4: '1234',
            pin_is_set: false
          }
  end

  let(:digital_wallet_token_body) do
    {
      'id' => 'dwt_11k9dfayz1qk71',
      'device' => {
        'name' => nil,
        'type' => nil,
        'location' => nil,
        'device_id' => nil,
        'ip_address' => nil,
        'phone_number' => nil
      },
      'status' => 'active',
      'card_id' => 'card_11k93cdeyyc1pt',
      'created_at' => Time.current.iso8601,
      'updated_at' => Time.current.iso8601,
      'fulfillment' => { 'status' => 'provisioned' },
      'token_service_provider' => {
        'network' => 'mastercard',
        'token_pan_last4' => nil,
        'pan_reference_id' => nil,
        'token_reference_id' => 'a9513f4c-9fa6-4107-bf09-a9a304bb75c2',
        'token_requestor_id' => '50110030273',
        'token_requestor_name' => 'apple_pay'
      }
    }
  end

  let(:bill_counterparty_get_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        status: 200,
        body: { id: SecureRandom.hex, status: 'submitted' }.to_json
      )
    )
  end

  let!(:counterparty_get_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        status: 200,
        body: {
          id: SecureRandom.hex,
          ach: {
            account_number: '123456789',
            routing_number: '987654321',
            account_type: 'checking'
          }
        }.to_json
      )
    )
  end

  before { allow(Vault::Client).to receive(:new).and_return(vault_client) }
end

RSpec.configure do |config|
  config.include_context 'vault client', include_vault_client: true
end
