require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Bills::Skipped do
  let(:user_team) { create(:team) }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end

  let(:bill) { create(:bill, creator: user, name: 'Cheese Emporium') }
  let(:bill_payment) do
    create(
      :bill_payment,
      account: account,
      creator: user,
      from: account,
      bill: bill,
      due_date: Date.parse('2021-05-26')
    )
  end

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: described_class::EVENT,
      meta: {
        id: bill_payment.id
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  before do
    user.pfm_user.update(first_name: 'Dennis')
    bill_payment.update!(canceler: user, canceled_at: Time.current)
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Cheese Emporium bill skipped' }
      let(:body) { 'Dennis skipped your Cheese Emporium bill due on May 26th.' }
      let(:meta) { event.meta.merge(grouping: 'bills') }
      let(:source) { bill }
      let(:team) { user_team }
    end
  end
end
