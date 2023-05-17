require 'rails_helper'

describe Resolvers::ZipcodeAutocomplete do
  let!(:user) { create(:user) }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end
  let(:args) { { address_prefix: '123 Test Rd', zipcode: '11010' } }

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(Address::Autocompleter).to_not receive(:new)
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(**args)
        ).to eq OpenStruct.new(
             city: nil,
             state: nil,
             state_abbr: nil,
             zipcode: nil
           )
      end
    end

    context 'with an authenticated user' do
      it 'returns the expected autocompleted object' do
        ac = Address::Autocompleter.new(zipcode: '', address_prefix: '')
        expect(ac).to receive(:city).and_return 'New York'
        expect(ac).to receive(:state).at_least(1).times.and_return 'NY'
        expect(Address::Autocompleter).to receive(:new).with(
          zipcode: '11010',
          address_prefix: '123 Test Rd'
        ).and_return ac
        expect(subject.resolve(**args)).to eq OpenStruct.new(
             city: 'New York',
             state: 'New York',
             state_abbr: 'NY',
             zipcode: '11010'
           )
      end
    end
  end
end
