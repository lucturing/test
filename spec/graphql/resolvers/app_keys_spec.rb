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
           google_maps_key: '',
           global_waitlist_on: true,
           token_id_key: '',
           platform_status_message: '',
           platform_status_level: '',
           april_enabled: false,
           april_banner_enabled: false
         )
    end

    it 'returns the expected response for a valid key' do
      allow(ENV).to receive(:fetch).with('MONEYPASS_KEY').and_return 'money'
      allow(ENV).to receive(:fetch).with('GOOGLE_MAPS_KEY').and_return 'maps'
      allow(ENV).to receive(:fetch).with('TOKEN_ID_KEY').and_return 'tokenid'
      allow(ENV).to receive(:fetch).with(
        'GLOBAL_WAITLIST_ON',
        false
      ).and_return 'true'
      allow(ENV).to receive(:fetch).with(
        'APRIL_ENABLED',
        'false'
      ).and_return 'false'
      allow(ENV).to receive(:fetch).with(
        'APRIL_BANNER_ENABLED',
        'false'
      ).and_return 'false'
      allow(SecureRandom).to receive(:hex).and_return 'good'

      expect(subject.resolve(zeta_app_key: app_key)).to eq OpenStruct.new(
           id: 'good',
           moneypass: 'money',
           google_maps_key: 'maps',
           global_waitlist_on: true,
           token_id_key: 'tokenid',
           platform_status_message: nil,
           platform_status_level: nil,
           april_enabled: false,
           april_banner_enabled: false
         )
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query appKeys($zetaAppKey: String!) {
          appKeys(zetaAppKey: $zetaAppKey) {
            id
            moneypass
            googleMapsKey
            globalWaitlistOn
            tokenIdKey
            platformStatusMessage
            platformStatusLevel
            aprilEnabled
            aprilBannerEnabled
          }
        }
      GRAPHQL

    before do
      allow(ENV).to receive(:fetch).and_return ''
      allow(ENV).to receive(:fetch).with('MONEYPASS_KEY').and_return 'money'
      allow(ENV).to receive(:fetch).with('GOOGLE_MAPS_KEY').and_return 'maps'
      allow(ENV).to receive(:fetch).with('TOKEN_ID_KEY').and_return 'tokenid'
      allow(ENV).to receive(:fetch).with(
        'GLOBAL_WAITLIST_ON',
        false
      ).and_return 'true'
      allow(ENV).to receive(:fetch).with('APRIL_ENABLED').and_return 'false'
      allow(ENV).to receive(:fetch).with(
        'APRIL_BANNER_ENABLED',
        'false'
      ).and_return 'false'
      SystemFeature.set(feature: 'platform_status_message', value: 'message')
      SystemFeature.set(feature: 'platform_status_level', value: 'info')
    end

    let(:response) do
      query(query_string, variables: { zeta_app_key: app_key }, context: {})
    end

    it 'should return the expected response' do
      puts response.inspect
      r = response.data['appKeys']
      expect(r['id']).to_not eq nil
      expect(r['moneypass']).to eq 'money'
      expect(r['googleMapsKey']).to eq 'maps'
      expect(r['globalWaitlistOn']).to eq true
      expect(r['tokenIdKey']).to eq 'tokenid'
      expect(r['platformStatusMessage']).to eq 'message'
      expect(r['platformStatusLevel']).to eq 'info'
      expect(r['aprilEnabled']).to eq false
      expect(r['aprilBannerEnabled']).to eq false
    end
  end
end
