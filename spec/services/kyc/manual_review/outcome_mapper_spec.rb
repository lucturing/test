require 'rails_helper'

RSpec.describe Kyc::ManualReview::OutcomeMapper do
  describe '#human_readable' do
    let(:result) { described_class.new(codes).human_readable }

    context 'fraud risk' do
      let(:codes) { ['Name Not Verified', 'Fraud Risk'] }
      it 'spits out the right requirements' do
        expect(result).to eq(
          ['Driver’s License, state ID, passport, or birth certificate']
        )
      end
    end

    context 'address issue' do
      let(:codes) { ['Address Not Verified'] }
      it 'spits out the right requirements' do
        expect(result).to eq(
          [
            'Govt-Issued ID with your current address, bank or credit card statement showing your name and current address, utility bill showing your name and current address, or tax return showing your name and current address'
          ]
        )
      end
    end

    context 'SSN issue' do
      let(:codes) { ['SSN Miskey'] }
      it 'spits out the right requirements' do
        expect(result).to eq(
          [
            'Govt-Issued ID AND one of the following: Social security card, Permanent Resident card, or tax return'
          ]
        )
      end
    end

    context 'unknown issue' do
      let(:codes) { ['Cat owner'] }

      it 'spits out the right requirements' do
        expect(result).to eq(['Driver’s License, state ID, or passport'])
      end
    end

    context 'Multiple issues' do
      let(:codes) do
        ['SSN Warning', 'DOB Miskey', 'Name Not Verified', 'Address Warning']
      end

      it 'spits out the right requirements' do
        expect(result).to contain_exactly(
          'Driver’s License, state ID, passport, or birth certificate',
          'Govt-Issued ID with your current address, bank or credit card statement showing your name and current address, utility bill showing your name and current address, or tax return showing your name and current address',
          'Govt-Issued ID AND one of the following: Social security card, Permanent Resident card, or tax return'
        )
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
        expect(result).to contain_exactly(
          'Driver’s License, state ID, passport, or birth certificate',
          'Govt-Issued ID with your current address, bank or credit card statement showing your name and current address, utility bill showing your name and current address, or tax return showing your name and current address',
          'Govt-Issued ID AND one of the following: Social security card, Permanent Resident card, or tax return'
        )
      end
    end
  end
end
