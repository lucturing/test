# == Schema Information
#
# Table name: teams
#
#  id                     :bigint           not null, primary key
#  archived_at            :datetime
#  archiver_type          :string
#  feature_adoption_level :integer          default(0), not null
#  feature_limited        :boolean          default(FALSE)
#  name                   :string           not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  archiver_id            :integer
#  creator_id             :bigint
#  household_id           :integer
#
# Indexes
#
#  index_teams_on_archived_at   (archived_at)
#  index_teams_on_creator_id    (creator_id)
#  index_teams_on_household_id  (household_id)
#
# Foreign Keys
#
#  fk_rails_...  (creator_id => users.id)
#
require 'rails_helper'

RSpec.describe Team, type: :model do
  let!(:user) { create :user, :with_partner }
  let!(:partner) { user.onboarding_partner }
  let!(:account_1) { create :account, :miser, owners: [user, partner] }
  let!(:account_2) { create :account, owners: [user, partner] }
  let!(:team) do
    build :team, accounts: [account_1, account_2], members: account_1.users
  end

  describe '#default_category' do
    let!(:team) { create :team }

    it 'has the expected attrs' do
      expect(team.default_category.name).to eq Tran::DEFAULT_CATEGORY
    end

    it 'has the expected attrs when no categories exist' do
      team.categories.destroy_all
      expect(team.reload.default_category.name).to eq Tran::DEFAULT_CATEGORY
    end
  end

  describe '#group_type' do
    context 'when only individual accounts are on the team' do
      let!(:team) do
        create :team, accounts: [create(:account, account_type: :individual)]
      end

      it 'returns "individual"' do
        expect(team.group_type).to eq('individual')
      end
    end

    context 'when no individual accounts exist' do
      it 'returns "couple"' do
        expect(team.group_type).to eq('couple')
      end
    end
  end

  describe '#instrument_update' do
    it 'is called on save' do
      expect(team).to receive(:instrument_update)
      team.save!
    end

    it 'is called on update' do
      team.save!
      expect(team).to receive(:instrument_update)
      team.update!(name: 'Cool Cats & Kittens')
    end

    it 'instruments an event for each user + account in the conversation' do
      expect(Notifications::Event).to receive(:instrument).with(
        Notifications::Event::FUNDING_OPTIONS_UPDATED,
        account_id: account_1.id,
        user_id: user.id,
        async?: true
      )
      expect(Notifications::Event).to receive(:instrument).with(
        Notifications::Event::FUNDING_OPTIONS_UPDATED,
        account_id: account_1.id,
        user_id: partner.id,
        async?: true
      )
      expect(Notifications::Event).to receive(:instrument).with(
        Notifications::Event::FUNDING_OPTIONS_UPDATED,
        account_id: account_2.id,
        user_id: user.id,
        async?: true
      )
      expect(Notifications::Event).to receive(:instrument).with(
        Notifications::Event::FUNDING_OPTIONS_UPDATED,
        account_id: account_2.id,
        user_id: partner.id,
        async?: true
      )
      team.update!(name: 'The Nothingness')
    end

    it 'does not instrument an event for non-name changes' do
      team.save!
      expect(Notifications::Event).to_not(
        receive(:instrument).with(
          Notifications::Event::FUNDING_OPTIONS_UPDATED,
          account_id: account_1.id,
          user_id: user.id
        )
      )
      team.update!(feature_limited: true)
    end
  end

  context 'with a persisted team' do
    before { team.save }

    describe '#on_dd_tier_for_month?' do
      it 'returns false if no team accounts have dd_payroll enabled this month' do
        expect(team.on_dd_tier_for_month?).to eq false
      end

      it 'returns true if a team account has dd payroll enabled last month' do
        d = 1.month.ago
        account_2.monthly_account_snapshots.create(
          month: d.month,
          year: d.year,
          dd_payroll: true
        )
        expect(
          team.on_dd_tier_for_month?(month: d.month, year: d.year)
        ).to eq true
      end
    end
  end
end
