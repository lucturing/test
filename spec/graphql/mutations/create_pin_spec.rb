require 'rails_helper'

describe Mutations::CreatePin do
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
        expect(subject.resolve(pin: 1234)).to eq OpenStruct.new(
          pin: nil,
          errors: [{
            path: ['attributes', 'user'],
            message: 'must be signed in'
          }]
        )
      end
    end

    context 'with an authenticated user' do
      it 'returns an error if the pin is invalid' do
        expect(subject.resolve(pin: 123)).to eq OpenStruct.new(
          pin: nil,
          errors: [{
            path: ['attributes', 'code'],
            message: 'is too short (minimum is 4 characters)'
          }]
        )
      end

      it 'creates the pin with the correct response if valid' do
        expect(subject.resolve(pin: 1234)).to eq OpenStruct.new(
          pin: 1234,
          errors: []
        )
      end
    end
  end
end