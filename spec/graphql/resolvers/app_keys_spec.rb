require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::AppKeys do
  let(:app_key) { AppKey::KEYS.first }
  let(:subject) { described_class.new(object: nil, context: {}, field: nil) }

  describe '#resolve' do
    it 'returns an empty response for an invalid key' do
      allow(SecureRandom).to receive(:hex).and_return 'good'
      expect(subject.resolve(zeta_app_key: 'yay!')).to eq OpenStruct.new(
           id: 'good',
           moneypass: '',
           plaid_public_key: '',
           plaid_callback_url: '',
           plaid_env: '',
           google_maps_key: ''
         )
    end

    it 'returns the expected response for a valid key' do
      allow(ENV).to receive(:fetch).with('MONEYPASS_KEY').and_return 'money'
      allow(ENV).to receive(:fetch).with('PLAID_PUBLIC_KEY').and_return 'pk'
      allow(ENV).to receive(:fetch).with('PLAID_CALLBACK_URL').and_return 'pc'
      allow(ENV).to receive(:fetch).with('PLAID_ENV').and_return 'penv'
      allow(ENV).to receive(:fetch).with('GOOGLE_MAPS_KEY').and_return 'maps'
      allow(SecureRandom).to receive(:hex).and_return 'good'
      expect(subject.resolve(zeta_app_key: app_key)).to eq OpenStruct.new(
           id: 'good',
           moneypass: 'money',
           plaid_public_key: 'pk',
           plaid_callback_url: 'pc',
           plaid_env: 'penv',
           google_maps_key: 'maps'
         )
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query appKeys($zetaAppKey: String!) {
          appKeys(zetaAppKey: $zetaAppKey) {
            id
            moneypass
            plaidPublicKey
            plaidCallbackUrl
            plaidEnv
            googleMapsKey
          }
        }
      GRAPHQL
    end

    before do
      allow(ENV).to receive(:fetch).with('MONEYPASS_KEY').and_return 'money'
      allow(ENV).to receive(:fetch).with('PLAID_PUBLIC_KEY').and_return 'pk'
      allow(ENV).to receive(:fetch).with('PLAID_CALLBACK_URL').and_return 'pc'
      allow(ENV).to receive(:fetch).with('PLAID_ENV').and_return 'penv'
      allow(ENV).to receive(:fetch).with('GOOGLE_MAPS_KEY').and_return 'maps'
    end

    let(:response) do
      query(query_string, variables: { zeta_app_key: app_key }, context: {})
    end

    it 'should return the expected response' do
      r = response.data['appKeys']
      expect(r['id']).to_not eq nil
      expect(r['moneypass']).to eq 'money'
      expect(r['plaidPublicKey']).to eq 'pk'
      expect(r['plaidCallbackUrl']).to eq 'pc'
      expect(r['plaidEnv']).to eq 'penv'
      expect(r['googleMapsKey']).to eq 'maps'
    end
  end
end
