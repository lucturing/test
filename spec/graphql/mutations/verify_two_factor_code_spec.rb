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

  before do
    allow_any_instance_of(User).to receive(:auth_token).and_return SecureRandom
                                      .hex
  end

  context 'user not found' do
    let(:ctx) { {} }
    let(:response) do
      subject.resolve(user_id: '987654321', duuid: duuid, code: 'valid')
    end

    it 'returns valid: false and error' do
      expect(response.user).to eq nil
      expect(response.token).to be nil
      expect(response.valid).to be false
      expect(response.login_unlocks_at).to be nil
      expect(response.login_locked).to be nil
      expect(response.remaining_login_attempts).to be nil
      expect(response.errors).to eq [
           { path: %w[attributes user], message: 'could not be found' }
         ]
    end
  end

  context 'valid code' do
    let(:response) do
      subject.resolve(
        user_id: user.id.to_s,
        duuid: duuid,
        code: 'valid',
        os_platform: 'android',
        device_name: 'obrien'
      )
    end

    it 'returns valid: true' do
      expect(response.user).to eq user
      expect(response.expired).to be false
      expect(response.valid).to be true
      expect(response.token).to eq user.auth_token
      expect(response.login_unlocks_at).to eq user.login_unlocks_at
      expect(response.login_locked).to eq user.login_locked?
      expect(response.remaining_login_attempts).to eq user
           .remaining_login_attempts
    end

    it 'registers the user device' do
      expect { response }.to change {
        user.device_registrations.last&.values_at(
          :duuid,
          :platform,
          :device_name
        )
      }.to([duuid, 'android', 'obrien'])
    end
  end

  context 'invalid code' do
    let(:response) do
      subject.resolve(user_id: user.id.to_s, duuid: duuid, code: 'invalid')
    end

    it 'returns valid: false and error' do
      expect(response.user).to eq nil
      expect(response.token).to be nil
      expect(response.expired).to be false
      expect(response.login_unlocks_at).to be nil
      expect(response.login_locked).to be false
      expect(response.remaining_login_attempts).to eq user
           .remaining_login_attempts
      expect(response.valid).to be false
      expect(response.errors).to eq [
           {
             message: "Whoops, that code isn't right. Try again.",
             path: %w[attributes twoFactorCode]
           }
         ]
    end

    context 'user keeps attempting' do
      it 'locks the users login' do
        req1 =
          subject.resolve(user_id: user.id.to_s, duuid: duuid, code: 'invalid')
        req2 =
          subject.resolve(user_id: user.id.to_s, duuid: duuid, code: 'invalid')
        req3 =
          subject.resolve(user_id: user.id.to_s, duuid: duuid, code: 'invalid')

        expect(req1.login_locked).to be false
        expect(req2.login_locked).to be false
        expect(req3.login_locked).to be true

        expect(req1.errors).to eq [
             {
               message: "Whoops, that code isn't right. Try again.",
               path: %w[attributes twoFactorCode]
             }
           ]

        expect(req2.errors).to eq [
             {
               message:
                 'You have 1 more attempt before the account will be put on a 30 minute pause.',
               path: %w[attributes twoFactorCode]
             }
           ]

        expect(req3.errors).to eq [
             {
               path: %w[attributes login],
               message: 'Has been temporarily disabled'
             }
           ]
      end
    end
  end

  context 'expired code' do
    let(:response) do
      subject.resolve(user_id: user.id.to_s, duuid: duuid, code: 'valid')
    end
    before { user.update(two_factor_code_issued_at: 10.minutes.ago) }

    it 'returns valid: false and error' do
      expect(response.user).to eq nil
      expect(response.token).to be nil
      expect(response.expired).to be true
      expect(response.login_unlocks_at).to be nil
      expect(response.login_locked).to be false
      expect(response.remaining_login_attempts).to eq user
           .remaining_login_attempts
      expect(response.valid).to be false
      expect(response.errors).to eq [
           {
             message: 'Whoops, that code is expired. Try again.',
             path: %w[attributes twoFactorCode]
           }
         ]
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation verifyTwoFactorCode($input: VerifyTwoFactorCodeInput!) {
          verifyTwoFactorCode(input: $input) {
            token
            expired
            valid
            loginUnlocksAt
            loginLocked
            remainingLoginAttempts
            user { id email }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    let(:response) do
      mutation(
        query_string,
        variables: {
          input: {
            user_id: user.id.to_s,
            code: 'valid',
            duuid: duuid
          }
        },
        context: {
          current_user: user
        }
      )
    end

    it 'should return the expected response' do
      result = response.data['verifyTwoFactorCode']
      expect(result).to eq(
        'token' => user.auth_token,
        'expired' => false,
        'valid' => true,
        'errors' => [],
        'loginUnlocksAt' => nil,
        'loginLocked' => false,
        'remainingLoginAttempts' => 5,
        'user' => {
          'id' => user.id.to_s,
          'email' => user.email
        }
      )
    end
  end
end
