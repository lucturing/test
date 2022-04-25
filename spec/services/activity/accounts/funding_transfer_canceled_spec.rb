require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::FundingTransferCanceled do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: described_class::EVENT,
      meta: {
        id: account.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'creates a new conversation with the correct copy' do
      expect { subject.process }.to change { user.conversations.count }.by(1)

      convo = user.conversations.last
      msg = <<~MSG
        Hi there #{user.first_name}!

        It looks like you canceled your recent transfer to your Zeta account. We understand that things come up, so we wanted to reach out and offer our help! Did you decide not to pursue Zeta after all? Or maybe you're waiting for payday. Whatever the case may be, we are so here for you! Just reply to this message, and we'll respond lickety-split.

        For real, though. If there was something that you didn't like about the process, or if it was confusing, let us know. We want to hear about it!
      MSG
      expect(convo).to have_attributes(
        subject: described_class::SUBJECT,
        helpdesk: true,
        chat_enabled: true,
        code: Conversation::PRODUCT_CODE
      )
      expect(convo.comments).to contain_exactly(
        an_object_having_attributes(body: msg)
      )
    end

    context 'related convo already exists' do
      let!(:existing) do
        create :conversation,
               subject: described_class::SUBJECT,
               code: Conversation::PRODUCT_CODE,
               users: [user]
      end

      it 'does not create a new conversation or comment' do
        expect { subject.process }.to_not(
          change { [Conversation.count, Comment.count] }
        )
      end
    end

    context 'account is funded' do
      let(:account) { create(:account, initially_funded_at: 10.minutes.ago) }

      it 'does not create a new conversation or comment' do
        expect { subject.process }.to_not(
          change { [Conversation.count, Comment.count] }
        )
      end
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
