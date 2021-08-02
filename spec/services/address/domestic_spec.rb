require 'rails_helper'

RSpec.describe Address::Domestic do
  describe '#postal_code' do
    subject do
      described_class.new(
        street_line_1: '123 Main St.',
        city: 'Las Vegas',
        state: 'Nevada',
        zip_code: '12345'
      )
    end

    it 'is the same as zip code' do
      expect(subject.postal_code).to eq '12345'
    end
  end
end
