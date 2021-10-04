require 'rails_helper'

RSpec.describe Fraud::CounterpartySync do
  describe '.enqueue_pending' do
    it 'enqueues unsynced plaid counterparties'
  end

  describe '#process' do
    context 'without external keys' do
      it 'sets sardine status to expected value'
    end

    context 'ACH data unavailable' do
      it 'sets sardine status to expected value'
    end

    context 'ACH data available' do
      it 'syncs plaid data to Sardine'
      it 'sets sardine status & sync timestamp to expected value'
    end
  end
end
