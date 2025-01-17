require 'rails_helper'

RSpec.describe Conversations::OnboardingConversationCreator do
  let(:account) { create(:account) }
  let(:users) { account.users }
  let(:team) { account.team }
  let(:source) { create(:tran, account:, amount_in_cents: 120_00) }

  describe '#process' do
    it 'creates a conversation' do
      expect do
        described_class.new(
          source:,
          team:,
          body: 'Hello',
          subject: 'Hi'
        ).process
      end.to change { source.reload.conversation }.from(nil).to(
        an_object_having_attributes(
          subject: 'Hi',
          chat_enabled: true,
          helpdesk: false,
          user_ids: users.pluck(:id),
          code: Conversation::GENERAL_CODE,
          label: 'Onboarding',
          sublabel: 'First Tran'
        )
      )
    end

    it 'creates a comment' do
      expect do
        described_class.new(
          source:,
          team:,
          body: 'Hello',
          subject: 'Hi'
        ).process
      end.to change { source.reload.conversation&.comments&.count || 0 }.by(1)

      expect(source.conversation.comments.last).to have_attributes(
        creator: Admin.sam,
        body: 'Hello'
      )
    end
  end
end
