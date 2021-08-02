require 'rails_helper'

RSpec.describe Address::Domestic do
  subject do
    described_class.new(
      street_line_1: '123 Main St.',
      city: 'Las Vegas',
      state: 'Nevada',
      postal_code: '12345'
    )
  end

  describe 'equality' do
    it 'is equal to another address with the same attributes' do
      expect(subject).to eq(
        described_class.new(
          street_line_1: '123 Main St.',
          city: 'Las Vegas',
          state: 'Nevada',
          postal_code: '12345'
        )
      )
    end

    it 'is not equal to another address with different attributes' do
      expect(subject).to_not(
        eq(
          described_class.new(
            street_line_1: '321 Main St.',
            city: 'Las Vegas',
            state: 'Nevada',
            postal_code: '12345'
          )
        )
      )
    end
  end

  describe '#blank?' do
    it 'is false with non-nil attributes' do
      expect(subject).to_not be_blank
    end

    it 'is true with blank attributes' do
      expect(described_class.new).to be_blank
    end
  end
end
