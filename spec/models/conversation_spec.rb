# == Schema Information
#
# Table name: conversations
#
#  id                             :bigint           not null, primary key
#  chat_enabled                   :boolean          default(FALSE), not null
#  code                           :string           default("general"), not null
#  deleted_at                     :datetime
#  helpdesk                       :boolean          default(FALSE)
#  helpdesk_status                :string           default("pending"), not null
#  is_welcome                     :boolean          default(FALSE)
#  label                          :string
#  product_raised                 :boolean          default(FALSE), not null
#  received_helpdesk_autoresponse :datetime
#  reminder_date                  :date
#  resolved_at                    :datetime
#  sam_disabled_at                :datetime
#  source_type                    :string
#  status                         :string           default("unread"), not null
#  subject                        :text
#  sublabel                       :string
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#  assigned_admin_id              :integer
#  resolved_by_id                 :integer
#  source_id                      :integer
#  team_id                        :bigint
#
# Indexes
#
#  index_conversations_on_assigned_admin_id          (assigned_admin_id)
#  index_conversations_on_chat_enabled               (chat_enabled)
#  index_conversations_on_code                       (code)
#  index_conversations_on_deleted_at                 (deleted_at)
#  index_conversations_on_helpdesk                   (helpdesk)
#  index_conversations_on_helpdesk_status            (helpdesk_status)
#  index_conversations_on_label                      (label)
#  index_conversations_on_product_raised             (product_raised)
#  index_conversations_on_reminder_date              (reminder_date)
#  index_conversations_on_reminder_date_and_status   (reminder_date,status)
#  index_conversations_on_resolved_at                (resolved_at)
#  index_conversations_on_resolved_by_id             (resolved_by_id)
#  index_conversations_on_source_type_and_source_id  (source_type,source_id)
#  index_conversations_on_status                     (status)
#  index_conversations_on_team_id                    (team_id)
#

require 'rails_helper'

RSpec.describe Conversation, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"

  describe 'validations' do
    let(:user) { create :user, :with_partner }
    let(:partner) { user.onboarding_partner }
    let!(:joint_team) { create :team, members: [user, partner] }
    let!(:solo_team) { create :team, members: [user] }

    describe 'team validation' do
      let(:convo) do
        build :conversation, users: [user, partner], team: solo_team
      end

      it 'is invalid when not all users are on the specified team' do
        expect(convo.valid?).to be false
        expect(convo.errors.full_messages).to eq [
             "Users must be all must be members of this conversation's team."
           ]
        convo.team = joint_team
        expect(convo.valid?).to be true
      end

      it 'is valid when no team is provided' do
        expect(
          build :conversation, users: [user, partner, create(:user)]
        ).to be_valid
      end
    end
  end
end
