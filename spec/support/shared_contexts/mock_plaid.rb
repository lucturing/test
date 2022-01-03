RSpec.shared_context 'mock plaid', shared_context: :metadata do
  let(:mocked_plaid_identity) do
    instance_double('PlaidApi::Identity', fetch: mocked_plaid_identity_response)
  end

  let(:mocked_plaid_auth) do
    instance_double('PlaidApi::Auth', retrieve: mocked_plaid_auth_response)
  end

  let(:mocked_plaid_balances) do
    instance_double('PlaidApi::Balances', fetch: mocked_plaid_balance_response)
  end

  # https://plaid.com/docs/api/products/#identityget
  let(:mocked_plaid_identity_response) do
    [
      {
        'account_id': 'BxBXxLj1m4HMXBm9WZZmCWVbPjX16EHwv99vp',
        'balances': {
          'available': 100,
          'current': 110,
          'iso_currency_code': 'USD',
          'limit': nil,
          'unofficial_currency_code': nil
        },
        'mask': '0000',
        'name': 'Plaid Checking',
        'official_name': 'Plaid Gold Standard 0% Interest Checking',
        'owners': [
          {
            'addresses': [
              {
                'data': {
                  'city': 'Malakoff',
                  'country': 'US',
                  'postal_code': '14236',
                  'region': 'NY',
                  'street': '2992 Cameron Road'
                },
                'primary': true
              },
              {
                'data': {
                  'city': 'San Matias',
                  'country': 'US',
                  'postal_code': '93405-2255',
                  'region': 'CA',
                  'street': '2493 Leisure Lane'
                },
                'primary': false
              }
            ],
            'emails': [
              {
                'data': 'accountholder0@example.com',
                'primary': true,
                'type': 'primary'
              },
              {
                'data': 'accountholder1@example.com',
                'primary': false,
                'type': 'secondary'
              },
              {
                'data':
                  'extraordinarily.long.email.username.123456@reallylonghostname.com',
                'primary': false,
                'type': 'other'
              }
            ],
            'names': ['Alberta Bobbeth Charleson'],
            'phone_numbers': [
              { 'data': '1112223333', 'primary': false, 'type': 'home' },
              { 'data': '1112224444', 'primary': false, 'type': 'work' },
              { 'data': '1112225555', 'primary': false, 'type': 'mobile' }
            ]
          }
        ],
        'subtype': 'checking',
        'type': 'depository'
      },
      {
        'account_id': '3gE5gnRzNyfXpBK5wEEKcymJ5albGVUqg77gr',
        'balances': {
          'available': 200,
          'current': 210,
          'iso_currency_code': 'USD',
          'limit': nil,
          'unofficial_currency_code': nil
        },
        'mask': '1111',
        'name': 'Plaid Saving',
        'official_name': 'Plaid Silver Standard 0.1% Interest Saving',
        'owners': [
          {
            'addresses': [
              {
                'data': {
                  'city': 'Malakoff',
                  'country': 'US',
                  'postal_code': '14236',
                  'region': 'NY',
                  'street': '2992 Cameron Road'
                },
                'primary': true
              },
              {
                'data': {
                  'city': 'San Matias',
                  'country': 'US',
                  'postal_code': '93405-2255',
                  'region': 'CA',
                  'street': '2493 Leisure Lane'
                },
                'primary': false
              }
            ],
            'emails': [
              {
                'data': 'accountholder0@example.com',
                'primary': true,
                'type': 'primary'
              },
              {
                'data': 'accountholder1@example.com',
                'primary': false,
                'type': 'secondary'
              },
              {
                'data':
                  'extraordinarily.long.email.username.123456@reallylonghostname.com',
                'primary': false,
                'type': 'other'
              }
            ],
            'names': ['Alberta Bobbeth Charleson'],
            'phone_numbers': [
              { 'data': '1112223333', 'primary': false, 'type': 'home' },
              { 'data': '1112224444', 'primary': false, 'type': 'work' },
              { 'data': '1112225555', 'primary': false, 'type': 'mobile' }
            ]
          }
        ],
        'subtype': 'savings',
        'type': 'depository'
      }
    ]
  end

  # https://plaid.com/docs/api/products/#auth
  let(:mocked_plaid_auth_response) do
    {
      'accounts': [
        {
          'account_id': 'vzeNDwK7KQIm4yEog683uElbp9GRLEFXGK98D',
          'balances': {
            'available': 100,
            'current': 110,
            'limit': nil,
            'iso_currency_code': 'USD',
            'unofficial_currency_code': nil
          },
          'mask': '9606',
          'name': 'Plaid Checking',
          'official_name': 'Plaid Gold Checking',
          'subtype': 'checking',
          'type': 'depository'
        }
      ],
      'numbers': {
        'ach': [
          {
            'account': '9900009606',
            'account_id': 'vzeNDwK7KQIm4yEog683uElbp9GRLEFXGK98D',
            'routing': '011401533',
            'wire_routing': '021000021'
          }
        ],
        'eft': [
          {
            'account': '111122223333',
            'account_id': 'vzeNDwK7KQIm4yEog683uElbp9GRLEFXGK98D',
            'institution': '021',
            'branch': '01140'
          }
        ],
        'international': [
          {
            'account_id': 'vzeNDwK7KQIm4yEog683uElbp9GRLEFXGK98D',
            'bic': 'NWBKGB21',
            'iban': 'GB29NWBK60161331926819'
          }
        ],
        'bacs': [
          {
            'account': '31926819',
            'account_id': 'vzeNDwK7KQIm4yEog683uElbp9GRLEFXGK98D',
            'sort_code': '601613'
          }
        ]
      },
      'item': {
        'available_products': %w[
          balance
          identity
          payment_initiation
          transactions
        ],
        'billed_products': %w[assets auth],
        'consent_expiration_time': nil,
        'error': nil,
        'institution_id': 'ins_117650',
        'item_id': 'DWVAAPWq4RHGlEaNyGKRTAnPLaEmo8Cvq7na6',
        'update_type': 'background',
        'webhook': 'https://www.genericwebhookurl.com/webhook'
      },
      'request_id': 'm8MDnv9okwxFNBV'
    }
  end

  # https://plaid.com/docs/api/products/#balance
  let(:mocked_plaid_balance_response) do
    {
      'accounts': [
        {
          'account_id': 'BxBXxLj1m4HMXBm9WZZmCWVbPjX16EHwv99vp',
          'balances': {
            'available': 100,
            'current': 110,
            'iso_currency_code': 'USD',
            'limit': nil,
            'unofficial_currency_code': nil
          },
          'mask': '0000',
          'name': 'Plaid Checking',
          'official_name': 'Plaid Gold Standard 0% Interest Checking',
          'subtype': 'checking',
          'type': 'depository'
        },
        {
          'account_id': 'dVzbVMLjrxTnLjX4G66XUp5GLklm4oiZy88yK',
          'balances': {
            'available': nil,
            'current': 410,
            'iso_currency_code': 'USD',
            'limit': 2000,
            'unofficial_currency_code': nil
          },
          'mask': '3333',
          'name': 'Plaid Credit Card',
          'official_name': 'Plaid Diamond 12.5% APR Interest Credit Card',
          'subtype': 'credit card',
          'type': 'credit'
        },
        {
          'account_id': 'Pp1Vpkl9w8sajvK6oEEKtr7vZxBnGpf7LxxLE',
          'balances': {
            'available': nil,
            'current': 65_262,
            'iso_currency_code': 'USD',
            'limit': nil,
            'unofficial_currency_code': nil
          },
          'mask': '7777',
          'name': 'Plaid Student Loan',
          'official_name': nil,
          'subtype': 'student',
          'type': 'loan'
        }
      ],
      'item': {
        'available_products': %w[balance identity investments],
        'billed_products': %w[assets auth liabilities transactions],
        'consent_expiration_time': nil,
        'error': nil,
        'institution_id': 'ins_3',
        'item_id': 'eVBnVMp7zdTJLkRNr33Rs6zr7KNJqBFL9DrE6',
        'update_type': 'background',
        'webhook': 'https://www.genericwebhookurl.com/webhook'
      },
      'request_id': 'qk5Bxes3gDfv4F2'
    }
  end

  before do
    allow(PlaidApi::Identity).to receive(:new).and_return(mocked_plaid_identity)
    allow(PlaidApi::Auth).to receive(:new).and_return(mocked_plaid_auth)
    allow(PlaidApi::Balances).to receive(:new).and_return(mocked_plaid_balances)
  end
end

RSpec.configure do |config|
  config.include_context 'mock plaid', mock_plaid: true
end
