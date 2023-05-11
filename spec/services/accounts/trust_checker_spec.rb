require 'rails_helper'

RSpec.describe Accounts::TrustChecker do
  let!(:account) { create(:account) }
  let(:subject) { described_class.new(account: account) }

  describe '#process' do
    it 'leaves the timestamp nil if not trust' do
      expect { subject.process }.to_not change(account, :ach_trusted_at)
    end

    it 'resets the timestamp if trusted but changing to untrusted' do
      t = Time.current
      account.update(ach_trusted_at: t)
      expect { subject.process }.to change(account, :ach_trusted_at)
        .from(t)
        .to(nil)
    end

    it 'updates the timestamp if the account is trusted' do
      cp = create(:counterparty, creator: account.users.first)
      xfers =
        5.times do
          create(
            :transfer,
            from: cp,
            to: account,
            status: 'sent',
            process_on: Date.today,
            creator: account.users.first,
            transaction_appeared_at: Time.current
          )
        end
      expect { subject.process }.to change(account, :ach_trusted_at).from(nil)
      expect(account.ach_trusted_at?).to eq true
    end
  end
end
