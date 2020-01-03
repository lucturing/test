require 'rails_helper'

describe Mutations::CreateUser do
  let(:subject) do
    described_class.new(
      object: nil,
      context: ctx,
      field: nil
    )
  end

  let(:pending_email) { build(:user).email }
  let(:pending_phone_number) { build(:user).phone_number }
  let(:resolve) { subject.resolve(email: pending_email, phone_number: pending_phone_number) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { { } }

      it 'returns the expected error response' do
        resolve.to eq OpenStruct.new(
          invitation: nil,
          errors: {
            path: 'user',
            message: 'must be signed in'
          }
        )
      end
    end
  end
end