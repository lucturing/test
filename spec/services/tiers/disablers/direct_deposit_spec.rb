require 'rails_helper'

RSpec.describe Tiers::Disablers::DirectDeposit do
  let!(:account) { create(:account, :with_team) }
  let(:subject) { described_class.new(obj: account) }

  describe '#process' do
    it 'disables the expected features' do
      expect(account.bank_features.find_by(name: 'mrdc').active?).to eq true
      expect(account.bank_features.find_by(name: 'wires').active?).to eq true
      subject.process
      expect(account.bank_features.find_by(name: 'mrdc').active?).to eq false
      expect(account.bank_features.find_by(name: 'wires').active?).to eq false
    end

    it 'creates an activity for each owner' do
      account.account_ownerships.last.destroy
      owner = account.owners.last
      expect(ActivityEvent).to receive(:create)
        .with(
          user: owner,
          event: 'vip_disabled',
          meta: {
            account_id: account.id,
            team_id: account.team.id
          }
        )
        .and_call_original
      subject.process
    end
  end
end
