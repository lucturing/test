require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::VerifySecureReentry do
  let!(:user) { create(:user, identity_id: SecureRandom.uuid) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  before do
    user.profile.update(ssn_token: '213371337', date_of_birth: '1990-12-12')
    allow_any_instance_of(User).to receive(:auth_token).and_return SecureRandom
                                      .hex
  end

  describe '#resolve' do
    context 'no existing user' do
      it 'returns an error if no user can be found' do
        expect(
          subject.resolve(
            universal_id: '123',
            date_of_birth: user.profile.date_of_birth,
            ssn_token: '1337'
          )
        ).to eq(
          OpenStruct.new(
            user: nil,
            email: nil,
            temp_pass: nil,
            login_unlocks_at: nil,
            login_locked: nil,
            remaining_login_attempts: nil,
            errors: [
              { path: %w[attributes universalId], message: 'is not valid' }
            ],
            auth_token: nil
          )
        )
      end
    end

    context 'valid credentials' do
      before { expect(SecureRandom).to receive(:hex).and_return '123' }

      it 'returns a new temp password' do
        expect(Heimdall::User).to receive(:update)
          .with(id: user.identity_id, data: { password: '123' })
          .and_return(
            OpenStruct.new(data: OpenStruct.new(id: user.identity_id))
          )
        expect(
          subject.resolve(
            universal_id: user.identity_id,
            date_of_birth: user.profile.date_of_birth,
            ssn_token: user.profile.ssn_token
          )
        ).to eq(
          OpenStruct.new(
            user: user,
            email: user.email,
            temp_pass: '123',
            login_unlocks_at: user&.login_unlocks_at,
            login_locked: user&.login_locked?,
            remaining_login_attempts: user&.remaining_login_attempts,
            errors: [],
            auth_token: user.auth_token
          )
        )
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation verifySecureReentry($input: VerifySecureReentryInput!) {
        verifySecureReentry(input: $input) {
          user {
            id
          }
          email
          tempPass
          loginUnlocksAt
          loginLocked
          remainingLoginAttempts
          errors {
            path
            message
          }
          authToken
        }
      }
      GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            universal_id: user.identity_id,
            date_of_birth: '1990-12-12',
            ssn_token: '213371337'
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      expect(Heimdall::User).to receive(:update)
        .with(id: user.identity_id, data: { password: '123' })
        .and_return(OpenStruct.new(data: OpenStruct.new(id: user.identity_id)))
      expect(SecureRandom).to receive(:hex).and_return '123'
      data = response.data['verifySecureReentry']
      expect(data).to match(
        'user' => {
          'id' => user.id.to_s
        },
        'email' => user.email,
        'tempPass' => '123',
        'loginUnlocksAt' => user&.login_unlocks_at,
        'loginLocked' => user&.login_locked?,
        'remainingLoginAttempts' => user&.remaining_login_attempts,
        'errors' => [],
        'authToken' => user.auth_token
      )
    end
  end
end
