require 'rails_helper'

RSpec.describe Address::Verifier do
  let(:street) { '100 Broadway St' }
  let(:city) { 'New York' }
  let(:state) { 'New York' }
  let(:zipcode) { '10010' }

  let(:subject) do
    described_class.new(
      street_address_one: street,
      city: city,
      state: state,
      zipcode: zipcode
    )
  end

  describe '#new' do
    it 'should raise an argument error with no arguments' do
      expect { described_class.new }.to raise_error ArgumentError
    end

    it 'expects a street_address_one' do
      expect {
        described_class.new(city: city, state: state, zipcode: zipcode)
      }.to raise_error ArgumentError
    end

    it 'expects a city' do
      expect {
        described_class.new(
          street_address_one: street,
          state: state,
          zipcode: zipcode
        )
      }.to raise_error ArgumentError
    end

    it 'expects a state' do
      expect {
        described_class.new(
          city: city,
          street_address_one: street,
          zipcode: zipcode
        )
      }.to raise_error ArgumentError
    end

    it 'expects a zipcode' do
      expect {
        described_class.new(
          city: city,
          state: state,
          street_address_one: street
        )
      }.to raise_error ArgumentError
    end
  end

  describe '#verified?' do
    it 'returns true if the verification results are deliverable' do
      expect(subject).to receive(:lob_results).and_return(
        { 'deliverability' => 'deliverable' }
      )
      expect(subject.verified?).to eq true
    end

    it 'returns true if the verification results are deliverable_missing_unit' do
      expect(subject).to receive(:lob_results).and_return(
        { 'deliverability' => 'deliverable_missing_unit' }
      )
      expect(subject.verified?).to eq true
    end

    it 'returns true if the verification results are deliverable_incorrect_unit' do
      expect(subject).to receive(:lob_results).and_return(
        { 'deliverability' => 'deliverable_incorrect_unit' }
      )
      expect(subject.verified?).to eq true
    end

    it 'returns false if the verification results are not deliverable' do
      expect(subject).to receive(:lob_results).and_return(
        { 'deliverability' => 'undeliverable' }
      )
      expect(subject.verified?).to eq false
    end
  end

  describe '#lob_results' do
    it 'calls to the lob api to get a deliverable verification' do
      VCR.use_cassette('lob/deliverable_address') do
        expect(subject.send(:lob_results)['deliverability']).to_not eq nil
      end
    end

    it 'safely handles an ArgumentError and returns a graceful error response' do
      expect(subject.client).to receive_message_chain(
        :us_verifications,
        :verify
      ).and_raise(ArgumentError)
      expect(subject.send(:lob_results)).to eq ({ 'deliverability' => 'error' })
    end
  end
end
