require 'rails_helper'

RSpec.describe Address::Autocompleter do
  let(:address_prefix) { '100 Broadway St' }
  let(:zipcode) { '10010' }
  let(:subject) do
    described_class.new(address_prefix: address_prefix, zipcode: zipcode)
  end

  describe '#new' do
    it 'should raise an argument error with no arguments' do
      expect { described_class.new }.to raise_error ArgumentError
    end

    it 'expects a address_prefix' do
      expect {
        described_class.new(zipcode: zipcode)
      }.to raise_error ArgumentError
    end

    it 'expects a zipcode' do
      expect {
        described_class.new(address_prefix: address_prefix)
      }.to raise_error ArgumentError
    end
  end

  describe '#city' do
    it 'returns the only city name if theres one suggestion' do
      expect(subject).to receive(:suggestions).at_least(1).time.and_return(
        [{ 'city' => 'NEW YORK' }]
      )
      expect(subject.city).to eq 'New York'
    end

    it 'returns the highest frequency city name if theres more than one suggestion' do
      expect(subject).to receive(:suggestions).at_least(1).time.and_return(
        [
          { 'city' => 'NEW YORK' },
          { 'city' => 'POUGHKEEPSIE' },
          { 'city' => 'POUGHKEEPSIE' }
        ]
      )
      expect(subject.city).to eq 'Poughkeepsie'
    end

    it 'returns nil if there is no suggestion' do
      expect(subject).to receive(:suggestions).at_least(1).time.and_return([])
      expect(subject.city).to eq nil
    end
  end

  describe '#state' do
    it 'returns the only state name if theres one suggestion' do
      expect(subject).to receive(:suggestions).at_least(1).time.and_return(
        [{ 'state' => 'New York' }]
      )
      expect(subject.state).to eq 'New York'
    end

    it 'returns the highest frequency state name if theres more than one suggestion' do
      expect(subject).to receive(:suggestions).at_least(1).time.and_return(
        [
          { 'state' => 'NEW YORK' },
          { 'state' => 'VIRGINIA' },
          { 'state' => 'VIRGINIA' }
        ]
      )
      expect(subject.state).to eq 'Virginia'
    end

    it 'returns nil if there is no suggestion' do
      expect(subject).to receive(:suggestions).at_least(1).time.and_return([])
      expect(subject.state).to eq nil
    end
  end

  describe '#lob_results' do
    it 'calls to the lob api to get a deliverable verification' do
      VCR.use_cassette('lob/address_autocompleter') do
        expect(subject.send(:lob_results)['suggestions']).to_not eq nil
      end
    end

    it 'safely handles an ArgumentError and returns a graceful error response' do
      expect(subject.client).to receive_message_chain(
        :us_autocompletions,
        :autocomplete
      ).and_raise(ArgumentError)
      expect(subject.send(:lob_results)).to eq ({ 'suggestions' => [] })
    end
  end

  describe '#suggestions' do
    it 'returns the value of the suggestions key in the lob results' do
      expect(subject).to receive(:lob_results).and_return(
        { 'suggestions' => [] }
      )
      expect(subject.send(:suggestions)).to eq []
    end
  end
end
