require 'rails_helper'

RSpec.describe Transfers::Processor do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:goal) { create(:goal, creator: user, user_ids: account.user_ids) }
  let(:xfer) do
    create(
      :transfer,
      from: goal, to: account, creator: user, amount_in_cents: 10_000
    )
  end

  let(:subject) { described_class.new(transfer: xfer) }

  describe '#new' do
    it 'expects a transfer argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#validate_transfer' do
    it 'doesnt raise any errors if the transfer is valid' do
      expect { subject.validate_transfer }.to_not raise_error
    end

    it 'raises if the transfer has already been processed' do
      xfer.processed_at = Time.now.utc
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        "#{xfer.id} has already been processed"
      )
    end

    it 'raises if the from is not a valid object' do
      xfer.from = User.new
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        "'from' must be an Account, Counterparty or a Goal"
      )
    end

    it 'raises if the to is not a valid object' do
      xfer.to = User.new
      expect { subject.validate_transfer }.to raise_error(
        Transfers::ProcessingError,
        "'to' must be an Account, Counterparty or a Goal"
      )
    end
  end

  describe '#handler' do
    it 'returns the correct handler for a goal to goal transfer' do
      xfer.to = Goal.new
      expect(subject.handler).to eq Transfers::Handlers::Book
    end

    it 'returns the correct handler for a goal to account transfer' do
      expect(subject.handler).to eq Transfers::Handlers::Book
    end

    it 'returns the correct handler for an account to a goal transfer' do
      xfer.from = account
      xfer.to = Goal.new
      expect(subject.handler).to eq Transfers::Handlers::Book
    end

    it 'returns the correct handler for an account to a counterparty transfer' do
      xfer.from = account
      xfer.to = create(:counterparty, creator: user)
      expect(subject.handler).to eq Transfers::Handlers::AccountAndCounterparty
    end

    it 'returns the correct handler for a counterparty to an account transfer' do
      xfer.from = create(:counterparty, creator: user)
      xfer.to = account
      expect(subject.handler).to eq Transfers::Handlers::AccountAndCounterparty
    end

    it 'returns the correct handler for a counterparty to a goal transfer' do
      xfer.from = create(:counterparty, creator: user)
      xfer.to = goal
      expect(subject.handler).to eq Transfers::Handlers::GoalAndCounterparty
    end

    it 'returns the correct handler for a goal to a counteparty transfer' do
      xfer.from = create(:counterparty, creator: user)
      xfer.to = goal
      expect(subject.handler).to eq Transfers::Handlers::GoalAndCounterparty
    end

    it 'raises an error if there is no valid handler' do
      xfer.from = User.new
      expect { subject.handler }.to raise_error(
        Transfers::ProcessingError,
        "#{xfer.id} does not have a handler"
      )
    end
  end
end
