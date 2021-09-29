require 'rails_helper'

RSpec.describe Limits::Upserter do
  let(:account) { create(:account) }
  let(:card) { create(:card, account: account) }
  let(:user) { account.users.first }

  let(:limit_restriction) do
    create(:limit_restriction, creator: user, limited_object: account)
  end

  let(:subject) { described_class.new(limited_object: account) }

  describe '#new' do
    it 'requires arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    context 'for an account' do
      it 'proxies the call to the account upserter' do
        lua = Limits::Upserters::Account.new(obj: account)
        expect(lua).to receive(:process)
        expect(Limits::Upserters::Account).to receive(:new).with(
          obj: account,
          context: nil
        ).and_return lua
        subject.process
      end
    end
    context 'for a card' do
      let(:subject) { described_class.new(limited_object: card) }

      it 'proxies the call to the card upserter' do
        lua = Limits::Upserters::Card.new(obj: card)
        expect(lua).to receive(:process)
        expect(Limits::Upserters::Card).to receive(:new).with(
          obj: card,
          context: nil
        ).and_return lua
        subject.process
      end
    end

    context 'for a different object' do
      let(:subject) { described_class.new(limited_object: account.users.first) }

      it 'records an error' do
        expect { subject.process }.to change(ErrorLog, :count).by(1)
        log = ErrorLog.last
        expect(log.location).to eq 'Limits::Upserter#process'
        expect(log.message).to eq 'User is not supported for limits'
        expect(log.source).to eq account.users.first
      end
    end
  end
end
