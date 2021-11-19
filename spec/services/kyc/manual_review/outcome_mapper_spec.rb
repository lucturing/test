require 'rails_helper'

RSpec.describe Kyc::ManualReview::OutcomeMapper do
  describe '#human_readable' do
    let(:result) { described_class.new(codes).human_readable }

    context 'fraud risk' do
      let(:codes) { ['Name Not Verified', 'Fraud Risk'] }
      it 'spits out the right requirements' do
        expect(result).to eq('Personal info copy')
      end
    end

    context 'address issue' do
      let(:codes) { ['Address Not Verified'] }
      it 'spits out the right requirements' do
        expect(result).to eq('Address copy')
      end
    end

    context 'SSN issue' do
      let(:codes) { ['SSN Miskey'] }
      it 'spits out the right requirements' do
        expect(result).to eq('SSN copy')
      end
    end

    context 'unknown issue' do
      let(:codes) { ['Cat owner'] }

      it 'spits out the right requirements' do
        expect(result).to eq('nuffin?')
      end
    end

    context 'no issue codes' do
      let(:codes) { [] }

      it 'spits out the right requirements' do
        expect(result).to eq('nuffin?')
      end
    end

    context 'Multiple issues' do
      let(:codes) do
        ['SSN Warning', 'DOB Miskey', 'Name Not Verified', 'Address Warning']
      end

      it 'spits out the right requirements' do
        expect(result).to eq('Address, PI, & SSN copy')
      end
    end

    context 'Multiple issues with unknown codes' do
      let(:codes) do
        [
          'SSN Warning',
          'DOB Miskey',
          'Name Not Verified',
          'Address Warning',
          'Cat owner'
        ]
      end

      it 'does not include unknown reqs' do
        expect(result).to eq('Address, PI, & SSN copy')
      end
    end
  end
end
