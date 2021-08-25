require 'rails_helper'

describe Mutations::EditPassword do
  let(:pfm_user) { create(:pfm_user, password: 'P@ssw0rd') }
  let!(:user) { create(:user, pfm_user: pfm_user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  context 'without an authenticated user' do
    it 'returns an error response' do
      resp =
        described_class
          .new(object: nil, context: {}, field: nil)
          .resolve(password: 'P@ssw0rd', new_password: 'P@ssw0rd!')
      expect(resp[:status]).to eq 'error'
      expect(resp[:errors]).to eq [
           { path: %w[attributes user], message: 'must be logged in' }
         ]
    end
  end

  context 'with an authenticated user' do
    it 'expects the password and new password to not be empty' do
      expect(
        subject.resolve(password: '', new_password: 'P@ssw0rd1')
      ).to eq OpenStruct.new(
           status: 'error',
           errors: [
             { path: %w[attributes password], message: 'cannot be empty' }
           ]
         )
      expect(
        subject.resolve(password: 'P@ssw0rd1', new_password: '')
      ).to eq OpenStruct.new(
           status: 'error',
           errors: [
             { path: %w[attributes newPassword], message: 'cannot be empty' }
           ]
         )
    end

    it 'updates the user password if valid and returns the correct response' do
      expect(pfm_user.valid_password?('P@ssw0rd')).to eq true
      expect(
        subject.resolve(password: 'P@ssw0rd', new_password: 'P@ssw0rd1')
      ).to eq OpenStruct.new(status: 'ok', errors: [])
      expect(pfm_user.valid_password?('P@ssw0rd')).to eq false
      expect(pfm_user.valid_password?('P@ssw0rd1')).to eq true
    end

    it 'doesnt update the password and returns an error response if not valid' do
      existing = pfm_user.encrypted_password
      expect(
        subject.resolve(password: 'P@ssw0rd', new_password: 'bleh')
      ).to eq OpenStruct.new(
           status: 'error',
           errors: [
             {
               path: %w[attributes password],
               message: 'is too short (minimum is 6 characters)'
             }
           ]
         )
      expect(pfm_user.reload.encrypted_password).to eq existing
    end

    it 'doesnt send the user profile changed mailer if the user has no account' do
      expect(UserMailer).to_not receive(:profile_changed)
      subject.resolve(password: 'P@ssw0rd', new_password: 'P@ssw0rd1')
    end

    it 'sends the user profile changed mailer if the user has an account' do
      account = create(:account)
      account.account_ownerships.destroy
      Accounts::OwnerAssigner.new(
        account: account,
        user: user,
        async_owner_sync: true
      ).process

      mailer = UserMailer.profile_changed(user: user, fields: %w[password])
      expect(mailer).to receive(:deliver)
      expect(UserMailer).to receive_message_chain(:profile_changed).with(
        user: user,
        fields: %w[password]
      ).and_return mailer
      subject.resolve(password: 'P@ssw0rd', new_password: 'P@ssw0rd1')
    end
  end
end
