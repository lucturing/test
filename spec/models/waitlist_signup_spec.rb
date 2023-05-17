# == Schema Information
#
# Table name: waitlist_signups
#
#  id          :bigint           not null, primary key
#  member_type :string           not null
#  metadata    :jsonb            not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  creator_id  :integer
#  member_id   :integer          not null
#  waitlist_id :integer          not null
#
# Indexes
#
#  index_waitlist_signups_on_member  (member_type,member_id)
#  member_waitlist_idx               (member_id,member_type,waitlist_id) UNIQUE
#

require 'rails_helper'

RSpec.describe WaitlistSignup, type: :model do
  let(:waitlist) { create(:waitlist, name: 'automation_plus') }
  let(:account) { create(:account) }
  let(:subject) do
    build(
      :waitlist_signup,
      member: account.team,
      creator: account.users.first,
      waitlist: waitlist
    )
  end
  describe '#notify_team' do
    it 'is called on create' do
      expect(subject).to receive(:notify_team)
      subject.save
    end

    it 'creates activity events for team members for automation plus' do
      subject.id = 1010
      expect(ActivityEvent).to receive(:create)
        .with(
          user: account.users.last,
          event: 'waitlist_enrolled',
          meta: {
            waitlist_signup_id: 1010,
            async: true
          }
        )
        .and_call_original
      subject.notify_team
    end

    context 'non automation plus waitlists' do
      let(:waitlist) { create(:waitlist, name: 'bills') }
      it 'doesnt create acitivty events for other waitlists' do
        expect { subject.notify_team }.to_not change(ActivityEvent, :count)
      end
    end
  end
end
