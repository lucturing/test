require 'rails_helper'

describe Mutations::EditPin do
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
        expect(subject.resolve(pin: 1234, new_pin: 4321)).to eq OpenStruct.new(
          pin: nil,
          errors: [{
            path: ['attributes', 'user'],
            message: 'must be signed in'
          }]
        )
      end
    end

    context 'with an authenticated user' do
      it 'returns an error if the pin cant be found' do
        expect(subject.resolve(pin: 1234, new_pin: 4321)).to eq OpenStruct.new(
          pin: nil,
          errors: [{
            path: ['attributes', 'pin'],
            message: 'could not be found'
          }]
        )
      end

      it 'creates the pin with the correct response if valid' do
        user.pfm_user.device_pins.create(code: 1234)
        expect(subject.resolve(pin: 1234, new_pin: 4321)).to eq OpenStruct.new(
          pin: 4321,
          errors: []
        )
      end
    end
  end
end