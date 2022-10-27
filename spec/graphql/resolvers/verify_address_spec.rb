require 'rails_helper'

describe Resolvers::VerifyAddress do
  let!(:user) { create(:user) }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end
  let(:args) do
    {
      street_address_one: '123 Test Rd',
      city: 'San Francisco',
      state: 'California',
      zipcode: '11010'
    }
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(Lob::Client).to_not receive(:new)
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(**args)
        ).to eq false
      end
    end

    context 'with an authenticated user' do
      it 'returns a true value when the address is verified' do
        verifier = Address::Verifier.new(**args)
        expect(verifier).to receive(:verified?).and_return true
        expect(Address::Verifier).to receive(:new).with(
          args
        ).and_return verifier
        expect(subject.resolve(**args)).to eq true
      end

      it 'returns a false value when the address is not verified' do
        verifier = Address::Verifier.new(**args)
        expect(verifier).to receive(:verified?).and_return false
        expect(Address::Verifier).to receive(:new).with(
          args
        ).and_return verifier
        expect(subject.resolve(**args)).to eq false
      end
    end
  end
end
