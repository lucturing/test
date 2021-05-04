require 'rails_helper'

describe Mutations::VerifyPasswordReset do
  let(:pfm_user) { create(:pfm_user, password: 'P@ssw0rd') }
  let!(:user) { create(:user, pfm_user: pfm_user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'raises an error if no 2FA code is provided' do
      expect { subject.resolve }.to raise_error ArgumentError
    end

    it 'expects a valid 2FA code' do
      expect {
        subject.resolve(code: user.reset_password_code)
      }.to_not raise_error
    end

    it 'returns an error response if a user with the matching reset password code doesnt exist' do
      expect(subject.resolve(code: '1234')).to eq OpenStruct.new(
           user: nil,
           email: nil,
           temp_pass: nil,
           login_locked: nil,
           login_unlocks_at: nil,
           remaining_login_attempts: nil,
           errors: [{ path: %w[attributes code], message: 'is not valid' }],
           auth_token: nil
         )
    end

    it 'returns the expected response if a matching user can be found' do
      expect(SecureRandom).to receive(:hex).and_return '123'
      expect(subject.resolve(code: user.reset_password_code)).to eq OpenStruct
           .new(
           user: user,
           email: user.email,
           temp_pass: '123',
           login_unlocks_at: user.login_unlocks_at,
           login_locked: user.login_locked?,
           remaining_login_attempts: user.remaining_login_attempts,
           errors: [],
           auth_token: user.pfm_user.auth_token
         )
    end

    it 'sets the user password to a temp password' do
      expect(SecureRandom).to receive(:hex).and_return 'Abc123def456'
      expect(pfm_user.valid_password?('Abc123def456')).to eq false
      subject.resolve(code: user.reset_password_code)
      expect(pfm_user.reload.valid_password?('Abc123def456')).to eq true
    end
  end
end
