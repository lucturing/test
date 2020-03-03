require 'rails_helper'

describe Mutations::VerifyUser do
  let(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) do
    described_class.new(
      object: nil,
      context: ctx,
      field: nil
    )
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { { } }

      it 'returns an error response' do
        expect(subject.resolve(code: 123123)).to eq OpenStruct.new(
          ok: false,
          errors: [{
            path: ['attributes', 'user'],
            message: 'must be signed in'
          }]
        )
      end
    end

    context 'with an authenticated user' do
      it 'returns an error if the code doesnt match' do
        expect(subject.resolve(code: 123321)).to eq OpenStruct.new(
          ok: false,
          errors: [{
            path: ['attributes', 'code'],
            message: 'is not valid'
          }]
        )
      end

      it 'verifies the user if the code is correct' do
        expect(user.verified_at).to eq nil
        expect(subject.resolve(code: user.verification_code)).to eq OpenStruct.new(
          ok: true,
          errors: []
        )
        expect(user.reload.verified_at).to_not eq nil
      end
    end
  end
end