RSpec.shared_context 'mock sardine', shared_context: :metadata do
  let(:expected_sardine_customer_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        {
          status: 200,
          # Example taken from https://docs.sardine.ai/api/reference/operation/v1-customers/
          body: {
            'level': 'low',
            'customer': {
              'level': 'low',
              'signals': [
                {
                  'key': 'phoneLevel',
                  'value': 'medium',
                  'reasonCodes': %w[PNA POL PP9 PPT]
                },
                { 'key': 'emailLevel', 'value': 'low' },
                { 'key': 'bankLevel', 'value': 'low' },
                { 'key': 'adverseMediaLevel', 'value': 'high' },
                { 'key': 'pepLevel', 'value': 'low' },
                { 'key': 'sanctionLevel', 'value': 'high' },
                {
                  'key': 'cryptoAddressLevel',
                  'value': 'high',
                  'reasonCodes': ['DRK']
                }
              ],
              'aml': {
                'adverseMedia': [
                  {
                    'sourceName':
                      'Indonesia - Alleged Terrorists and Terrorist Organizations',
                    'sourceUrl':
                      'http://www.ppatk.go.id/link/read/23/dttot-proliferasi-wmd.html',
                    'category': 'STER',
                    'subCategory': 'SWTD',
                    'description':
                      'This entity appears on Republic of Indonesia List of Suspected Terrorists and Terrorist Organizations (DTTOT).'
                  }
                ],
                'sanction': [
                  {
                    'sourceName':
                      'Indonesia - Alleged Terrorists and Terrorist Organizations',
                    'sourceUrl':
                      'http://www.ppatk.go.id/link/read/23/dttot-proliferasi-wmd.html',
                    'description':
                      'This entity appears on Republic of Indonesia List of Suspected Terrorists and Terrorist Organizations (DTTOT).'
                  }
                ]
              }
            },
            'checkpoints': {
              'aml': {
                'amlRiskLevel': {
                  'value': 'medium',
                  'ruleIds': [15]
                }
              },
              'customer': {
                'customerPurchaseLevel': {
                  'value': 'low',
                  'ruleIds': [120, 124]
                },
                'emailLevel': {
                  'value': 'medium',
                  'ruleIds': [3]
                },
                'historicalLevel': {
                  'value': 'low',
                  'ruleIds': [124]
                },
                'riskLevel': {
                  'value': 'medium',
                  'ruleIds': [3]
                }
              }
            }
          }.to_json
        }
      )
    )
  end

  let(:expected_sardine_risk_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        status: 200,
        # Example taken from https://docs.sardine.ai/api/reference/operation/v1-cards-authorizations/
        body: {
          'level': 'high',
          'amlLevel': 'high',
          'checkpoints': {
            'issuingRisk': {
              'level': {
                'ruleIds': [123],
                'value': 'high'
              }
            },
            'issuingAML': {
              'amlLevel': {
                'ruleIds': [124],
                'value': 'high'
              }
            }
          }
        }.to_json
      )
    )
  end

  let(:expected_sardine_bank_tx_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        status: 200,
        # Example taken from https://docs.sardine.ai/api/reference/operation/v1-bank/
        body: {
          status: 'Success',
          sessionKey: '5f06c08e-0793-11eb-adc1-0242ac120002'
        }.to_json
      )
    )
  end

  let(:expected_sardine_feedback_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        status: 200,
        # Example taken from https://docs.sardine.ai/api/reference/operation/v1-bank/
        body: { status: 'Success' }.to_json
      )
    )
  end

  before do
    allow(Vault::Client).to receive(:new).and_return(vault_client)
    allow(vault_client).to receive(:sardine_customer_api).and_return(
      instance_double(
        'Vault::Interfaces::Sardine::Customer',
        submit_onboarding_info: expected_sardine_customer_response,
        submit_transaction_data: expected_sardine_customer_response
      )
    )
    allow(vault_client).to receive(:sardine_bank_api).and_return(
      instance_double(
        'Vault::Interfaces::Sardine::Bank',
        submit_plaid_transaction_data: expected_sardine_bank_tx_response
      )
    )
    allow(vault_client).to receive(:sardine_risk_api).and_return(
      instance_double(
        'Vault::Interfaces::Sardine::Risk',
        submit_transaction_data: expected_sardine_risk_response
      )
    )
    allow(vault_client).to receive(:sardine_feedback_api).and_return(
      instance_double(
        'Vault::Interfaces::Sardine::Feedback',
        card_tx_posted: expected_sardine_feedback_response,
        transfer_posted: expected_sardine_feedback_response,
        transfer_chargeback: expected_sardine_feedback_response
      )
    )
  end
end

RSpec.configure do |config|
  config.include_context 'mock sardine', mock_sardine: true
end
