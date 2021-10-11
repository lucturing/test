require 'rails_helper'

RSpec.describe Accounts::TransferVelocityDeducer do
  let!(:account) { create(:account) }

  let(:subject) { described_class.new(account: account) }

  describe '#new' do
    it 'requires an account argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end

    it 'initializes the construct for load dates' do
      expect(subject.load_dates).to eq(
        { ach_credit: {}, ach_debit: {}, wire: {} }
      )
    end
  end

  describe '#transfers' do
    pending
  end

  describe '#recurring_transfers' do
    pending
  end

  describe '#schedule' do
    pending
  end
end
