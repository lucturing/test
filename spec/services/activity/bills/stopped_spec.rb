require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Bills::Stopped do
  let(:user_team) { create(:team) }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end

  let(:bill) do
    create(:bill, creator: user, name: 'Anti-Chocolate', account: account)
  end

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: described_class::EVENT,
      meta: {
        id: bill.id
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  before do
    user.pfm_user.update(first_name: 'Brett')
    Bills::Destroyer.new(bill: bill, user: user).process
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Anti-Chocolate bill stopped' }
      let(:body) { 'Brett stopped all future Anti-Chocolate bills.' }
      let(:meta) { event.meta.merge(grouping: 'bills') }
      let(:source) { bill }
      let(:team) { user_team }
    end
  end
end
