require 'rails_helper'

RSpec.describe Statements::Notifier do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:team) { user.accounts.first.team }

  let(:subject) { described_class.new(user: user) }

  describe '#process' do
    context 'when the user has not yet been notified' do
      it 'sends an email' do
        expect(AccountMailer).to receive(:monthly_statement)
          .with(user: user, date: Date.current)
          .and_call_original
        subject.process
      end
    end

    context 'when the user has already been notified' do
      it 'does not send an email' do
        IdempotencyKey.create(
          key: subject.send(:ikey_slug),
          location: subject.class.name
        )
        expect(AccountMailer).to_not receive(:monthly_statement)
        subject.process
      end
    end
  end
end
