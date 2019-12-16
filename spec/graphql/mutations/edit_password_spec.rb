require 'rails_helper'

describe Mutations::EditPassword do
  let(:pfm_user) { create(:pfm_user, password: 'P@ssw0rd') }
  let!(:user) { create(:user, pfm_user: pfm_user) }
  let(:ctx) { { current_user: user } }
  let(:subject) do
    described_class.new(
      object: nil,
      context: ctx,
      field: nil
    )
  end

  context 'without an authenticated user' do
    it 'returns an error response' do
      resp = described_class.new(
        object: nil,
        context: {},
        field: nil
      ).resolve(password: 'P@ssw0rd', new_password: 'P@ssw0rd!')
      expect(resp[:status]).to eq 'error'
      expect(resp[:errors]).to eq [{
        path: ["attributes", "user"],
        message: 'must be logged in'
      }]
    end
  end

  context 'with an authenticated user' do
    it 'expects the password and new password to not be empty' do
      expect(subject.resolve(password: '', new_password: 'P@ssw0rd1')).to eq OpenStruct.new(
        status: 'error',
        errors: [{
          path: ["attributes", "password"],
          message: 'cannot be empty'
        }]
      )
      expect(subject.resolve(password: 'P@ssw0rd1', new_password: '')).to eq OpenStruct.new(
        status: 'error',
        errors: [{
          path: ["attributes", "newPassword"],
          message: 'cannot be empty'
        }]
      )
    end

    it 'updates the user password if valid and returns the correct response' do
      expect(pfm_user.valid_password?('P@ssw0rd')).to eq true
      expect(subject.resolve(
        password: 'P@ssw0rd',
        new_password: 'P@ssw0rd1'
      )).to eq OpenStruct.new(
        status: 'ok',
        errors: []
      )
      expect(pfm_user.valid_password?('P@ssw0rd')).to eq false
      expect(pfm_user.valid_password?('P@ssw0rd1')).to eq true
    end

    it 'doesnt update the password and returns an error response if not valid' do
      existing = pfm_user.encrypted_password
      expect(subject.resolve(
        password: 'P@ssw0rd',
        new_password: 'bleh'
      )).to eq OpenStruct.new(
        status: 'error',
        errors: [{path: ["attributes", "password"], message: "is too short (minimum is 6 characters)" }]
      )
      expect(pfm_user.reload.encrypted_password).to eq existing
    end

  end
end