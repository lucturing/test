require 'rails_helper'

describe Mutations::VerifyPasswordReset do
  let!(:user) { create(:user, reset_password_code: 1234) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  before do
    allow_any_instance_of(User).to receive(:auth_token).and_return SecureRandom
                                      .hex
  end

  describe '#resolve' do
    it 'raises an error if no 2FA code is provided' do
      expect { subject.resolve }.to raise_error ArgumentError
    end

    context 'with an invalid code' do
      it 'returns an error response if a user with the matching reset password code doesnt exist' do
        expect(subject.resolve(code: '12345')).to eq OpenStruct.new(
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
    end

    context 'with a valid code' do
      it 'returns the expected response' do
        expect(SecureRandom).to receive(:hex).and_return '123'
        expect(user).to receive(:update_password).with('123').and_return true
        expect(User).to receive(:find_by).with(
          reset_password_code: 1234
        ).and_return user
        expect(subject.resolve(code: user.reset_password_code)).to eq OpenStruct
             .new(
             user: user,
             email: user.email,
             temp_pass: '123',
             login_unlocks_at: user.login_unlocks_at,
             login_locked: user.login_locked?,
             remaining_login_attempts: user.remaining_login_attempts,
             errors: [],
             auth_token: user.auth_token
           )
      end
    end
  end
end
