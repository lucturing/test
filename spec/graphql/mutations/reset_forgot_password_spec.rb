require 'rails_helper'

describe Mutations::ResetForgotPassword do
  let(:token) { 123_456 }
  let(:user) { create(:user, reset_password_code: 123_456) }
  let(:context) { {} }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end
  let(:resolve) { subject.resolve(password: 'P@ssw0rd', token: token) }

  # describe '#resolve' do
  #   it 'returns an error if the password is empty' do
  #     expect(
  #       subject.resolve(
  #         password: '', email: user.email, new_password: ''
  #       )
  #     ).to eq OpenStruct.new(
  #          status: 'error',
  #          errors: [
  #            { path: %w[attributes password], message: 'cannot be empty' }
  #          ]
  #        )
  #   end

  #   it 'returns an error if the token is empty' do
  #     expect(
  #       subject.resolve(password: 'P@ssw0rd', token: '', email: user.email)
  #     ).to eq OpenStruct.new(
  #          status: 'error',
  #          errors: [{ path: %w[attributes token], message: 'cannot be empty' }]
  #        )
  #   end

  #   it 'returns an error if the token doesnt match' do
  #     expect(
  #       subject.resolve(password: 'P@ssw0rd', token: '1234', email: user.email)
  #     ).to eq OpenStruct.new(
  #          status: 'error',
  #          errors: [{ path: %w[attributes token], message: 'is invalid' }]
  #        )
  #   end

  #   it 'returns an error if the password cant be updated' do
  #     expect(
  #       subject.resolve(password: 'fail', token: token, email: user.email)
  #     ).to eq OpenStruct.new(
  #          status: 'error',
  #          errors: [
  #            {
  #              path: %w[attributes password],
  #              message: 'is too short (minimum is 6 characters)'
  #            }
  #          ]
  #        )
  #   end

  #   it 'updates the password with a success response if successful' do
  #     result =
  #       subject.resolve(password: 'P@ssw0rd', token: token, email: user.email)
  #     expect(result[:status]).to eq 'ok'
  #     expect(result[:auth_token]).to_not eq nil
  #     expect(result[:errors]).to eq []
  #   end
  # end
end
