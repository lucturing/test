require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::VerifyTwoFactorCode do
  let(:user) do
    create :user,
           two_factor_code: 'valid',
           two_factor_code_issued_at: Time.current - 1.minute
  end
  let(:duuid) { 'device-uuid' }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  context 'user not logged in' do
    let(:ctx) { {} }
    let(:response) { subject.resolve(duuid: duuid, code: 'valid') }

    it 'returns valid: false and error' do
      expect(response.valid).to be false
      expect(response.errors).to eq [
           { path: %w[attributes user], message: 'must be logged in' }
         ]
    end
  end

  context 'valid code' do
    let(:response) { subject.resolve(duuid: duuid, code: 'valid') }

    it 'returns valid: true' do
      expect(response.expired).to be false
      expect(response.valid).to be true
    end

    it 'registers the user device' do
      expect { response }.to change {
        user.device_registrations.last&.duuid
      }.from(nil).to(duuid)
    end
  end

  context 'invalid code' do
    let(:response) { subject.resolve(duuid: duuid, code: 'invalid') }

    it 'returns valid: false and error' do
      expect(response.expired).to be false
      expect(response.valid).to be false
      expect(response.errors).to eq [
           { message: 'Is not valid.', path: %w[attributes twoFactorCode] }
         ]
    end
  end

  context 'expired code' do
    let(:response) { subject.resolve(duuid: duuid, code: 'valid') }
    before { user.update(two_factor_code_issued_at: 10.minutes.ago) }

    it 'returns valid: false and error' do
      expect(response.expired).to be true
      expect(response.valid).to be false
      expect(response.errors).to eq [
           { message: 'Is expired.', path: %w[attributes twoFactorCode] }
         ]
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        mutation verifyTwoFactorCode($input: VerifyTwoFactorCodeInput!) {
          verifyTwoFactorCode(input: $input) {
            expired
            valid
            errors {
              path
              message
            }
          }
        }
      GRAPHQL
    end

    let(:response) do
      mutation(
        query_string,
        variables: { input: { code: 'valid', duuid: duuid } },
        context: { current_user: user }
      )
    end

    it 'should return the expected response' do
      expect(response.data['verifyTwoFactorCode']['expired']).to be false
      expect(response.data['verifyTwoFactorCode']['valid']).to be true
      expect(response.data['verifyTwoFactorCode']['errors']).to eq []
    end
  end
end
