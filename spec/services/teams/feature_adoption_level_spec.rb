require 'rails_helper'

RSpec.describe Teams::FeatureAdoptionLevel do
  let(:team) { create :team }
  subject { described_class.new(team: team) }

  describe '.update' do
    let(:team) { create :team, accounts: [account], feature_adoption_level: 1 }
    let(:account) { create :account, initially_funded_at: Time.current }
    let!(:goal) { create :goal, account: account }

    it 'updates the teams feature adoption level' do
      expect { described_class.update(team: team) }.to change {
          team.reload.feature_adoption_level
        }
        .from(1)
        .to(2)
    end
  end

  describe '#derive' do
    context 'when a team has no funded accounts' do
      it 'returns 0' do
        expect(subject.derive).to eq 0
      end
    end

    context 'when a team has a funded account' do
      let(:account) { create :account, initially_funded_at: Time.current }
      let(:team) { create :team, accounts: [account] }

      it 'returns 1' do
        expect(subject.derive).to eq 1
      end
    end

    context 'when a team has an unfunded account, but has a goal' do
      let(:account) { create :account }
      let!(:goal) { create :goal, account: account }
      let(:team) { create :team, accounts: [account] }

      it 'returns 1' do
        expect(subject.derive).to eq 1
      end
    end

    context 'when a team has an unfunded account, but has a goal & bill' do
      let(:account) { create :account }
      let!(:goal) { create :goal, account: account }
      let!(:bill) { create :bill, account: account }
      let(:team) { create :team, accounts: [account] }

      it 'returns 2' do
        expect(subject.derive).to eq 2
      end
    end

    context 'when a team has a funded account with a goal & bill' do
      let(:account) { create :account, initially_funded_at: Time.current }
      let!(:goal) { create :goal, account: account }
      let!(:bill) { create :bill, account: account }
      let(:team) { create :team, accounts: [account] }

      it 'returns 3' do
        expect(subject.derive).to eq 3
      end
    end

    context 'when a team already has a high level' do
      let(:team) { create :team, feature_adoption_level: 3 }

      it 'does not return a lower level' do
        expect(subject.derive).to eq 3
      end
    end
  end
end
