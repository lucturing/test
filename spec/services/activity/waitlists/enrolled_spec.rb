require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Waitlists::Enrolled do
  let!(:waitlist) { Waitlist.create(name: 'automation_plus') }
  let!(:account) { create(:account) }
  let(:team) { account.team }
  let(:user) { team.members.first }
  let(:partner) { team.members.last }
  let(:waitlist_signup) do
    create(:waitlist_signup, waitlist: waitlist, member: team, creator: partner)
  end

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'waitlist_enrolled',
      meta: {
        waitlist_signup_id: waitlist_signup.id
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(Activity::Waitlists::Enrolled::EVENT).to eq 'waitlist_enrolled'
    end
  end

  describe '#process' do
    before { team.update(name: 'Lunabear') }
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { "Automation+ you're on the list ⏳" }
      let(:body) do
        "#{partner.first_name} added Team Lunabear to the waitlist. This feature is in high demand and you'll get access shortly."
      end
      let(:meta) do
        {
          'waitlist_signup_id' => waitlist_signup.id,
          :grouping => 'waitlists',
          :team_id => team.id.to_s,
          :waitlist => 'automation_plus'
        }
      end
      let(:expires_at) { 2.weeks.from_now }
      let(:team) { account.team }
    end

    it 'creates a push notification to the user' do
      creator =
        PushNotifications::Creator.new(
          user: user,
          title: '',
          body: '',
          event: ''
        )
      allow(Alert).to receive(:create).and_return OpenStruct.new(id: 123)
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: "Automation+ you're on the list ⏳",
        body:
          "#{partner.first_name} added Team Lunabear to the waitlist. Tap here to learn more.",
        event: 'waitlist_enrolled',
        no_rollup: true,
        priority: 'high',
        meta: {
          'waitlist_signup_id' => waitlist_signup.id,
          :grouping => 'waitlists',
          :team_id => team.id.to_s,
          :waitlist => 'automation_plus',
          :alert_id => 123
        }
      ).and_return creator

      subject.process
    end
  end
end
